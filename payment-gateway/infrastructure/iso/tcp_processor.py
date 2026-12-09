"""TCP client for authkig ISO8583."""

import logging
import re
import socket
import ssl
import tempfile
from collections.abc import Callable

from config.settings import Settings
from domain.authorization import (
    AuthorizationResult,
    AuthorizationStatus,
    AuthorizeCommand,
    VoidCommand,
)
from domain.balance import BalanceCommand, BalanceResult
from domain.exceptions import (
    IsoPackError,
    ProcessorUnavailable,
    ProcessorUnreachable,
)
from domain.reversal import ReversalResult, ReverseCommand
from infrastructure.iso.message_builder import (
    build_balance_request,
    build_purchase_request,
    build_reversal_request,
    build_void_request,
)
from infrastructure.iso.packer import IsoMessage, pack_iso, unpack_iso
from infrastructure.iso.response_mapper import (
    invalid_reversal_result,
    map_balance_response,
    map_iso_response,
    map_reversal_response,
)

logger = logging.getLogger(__name__)
_SSL_REASON = re.compile(r"[A-Z][A-Z0-9_]{0,63}\Z", re.ASCII)
_VALID_MTIS = frozenset({"0100", "0200", "0400"})
_EXPECTED_RESPONSE_MTIS = {"0100": "0110", "0200": "0210", "0400": "0410"}


def _log_transport_error(stage: str, mti: str, exc: Exception) -> None:
    # Never log exception text: it may contain sensitive request data.
    reason = exc.reason if isinstance(exc, ssl.SSLError) else None
    if (
        not isinstance(reason, str)
        or not _SSL_REASON.fullmatch(reason)
        or re.search(r"\d{6}", reason)
    ):
        reason = None
    errno = exc.errno if isinstance(exc, OSError) else None
    logger.error(
        "ISO transport failed stage=%s mti=%s error_type=%s errno=%s tls_reason=%s",
        stage,
        mti if mti in _VALID_MTIS else "unknown",
        type(exc).__name__,
        errno if isinstance(errno, int) else None,
        reason,
    )


class TcpIsoProcessor:
    def __init__(self, settings: Settings) -> None:
        self._settings = settings

    def authorize(self, command: AuthorizeCommand) -> AuthorizationResult:
        request = build_purchase_request(command, self._settings)
        return self._send(request, map_iso_response, _invalid_authorization)

    def void(self, command: VoidCommand) -> AuthorizationResult:
        request = build_void_request(command, self._settings)
        return self._send(request, map_iso_response, _invalid_authorization)

    def reverse(self, command: ReverseCommand) -> ReversalResult:
        request = build_reversal_request(command, self._settings)
        return self._send(request, map_reversal_response, invalid_reversal_result)

    def balance(self, command: BalanceCommand) -> BalanceResult:
        request = build_balance_request(command, self._settings)
        return self._send(request, map_balance_response, _invalid_balance)

    def _send[T: (AuthorizationResult, BalanceResult, ReversalResult)](
        self,
        request: IsoMessage,
        mapper: Callable[[IsoMessage], T],
        fallback: Callable[[], T],
    ) -> T:
        try:
            frame = pack_iso(request)
        except (ValueError, UnicodeEncodeError) as exc:
            raise IsoPackError("No se pudo armar el mensaje ISO") from exc

        try:
            response_frame = self._exchange(frame, request.mtype)
        except (TimeoutError, OSError, ConnectionError) as exc:
            raise ProcessorUnavailable() from exc

        try:
            response = unpack_iso(response_frame)
        except IsoPackError:
            # El autorizador devuelve el comercio de la terminal en DE42 con
            # seis bytes. Aceptar la variante solo si corresponde al pedido.
            expected_merchant = request.merchid_42.rstrip()
            expected_mti = _EXPECTED_RESPONSE_MTIS.get(request.mtype)
            if expected_mti is not None and len(expected_merchant) == 6:
                try:
                    response = unpack_iso(response_frame, merchant_field_length=6)
                    if (
                        response.mtype != expected_mti
                        or response.merchid_42 != expected_merchant
                        or response.systracenum_11 != request.systracenum_11
                        or response.termid_41 != request.termid_41
                        or response.procode_3 != request.procode_3
                    ):
                        raise IsoPackError("Respuesta ISO no coincide con solicitud")
                except IsoPackError:
                    logger.warning("ISO response invalid mti=%s", request.mtype)
                    return fallback()
            else:
                logger.warning(
                    "ISO response invalid mti=%s",
                    request.mtype if request.mtype in _VALID_MTIS else "unknown",
                )
                return fallback()
        return mapper(response)

    def _exchange(self, frame: bytes, mti: str) -> bytes:
        host = self._settings.iso_host
        port = self._settings.iso_port
        connect_timeout = self._settings.iso_connect_timeout_seconds
        read_timeout = self._settings.iso_read_timeout_seconds

        try:
            connection = socket.create_connection(
                (host, port),
                timeout=connect_timeout,
            )
        except (TimeoutError, OSError, ConnectionError) as exc:
            _log_transport_error("connect", mti, exc)
            raise ProcessorUnreachable() from exc

        with connection as sock:
            stage = "tls"
            try:
                if self._settings.iso_tls_enabled:
                    sock = self._wrap_tls(sock)
                stage = "send"
                sock.settimeout(read_timeout)
                sock.sendall(frame)
                stage = "read_header"
                header = _recv_exact(sock, 2)
                length = (header[0] << 8) | header[1]
                stage = "read_body"
                body = _recv_exact(sock, length)
                return header + body
            except (OSError, ValueError, ProcessorUnreachable) as exc:
                _log_transport_error(stage, mti, exc)
                raise

    def _wrap_tls(self, connection: socket.socket) -> ssl.SSLSocket:
        context = ssl.create_default_context()
        certificate = self._settings.iso_tls_client_certificate_pem
        private_key = self._settings.iso_tls_client_private_key_pem
        if bool(certificate) != bool(private_key):
            raise ProcessorUnreachable()
        if certificate and private_key:
            with (
                tempfile.NamedTemporaryFile(mode="w") as certificate_file,
                tempfile.NamedTemporaryFile(mode="w") as private_key_file,
            ):
                certificate_file.write(certificate)
                certificate_file.flush()
                private_key_file.write(private_key)
                private_key_file.flush()
                context.load_cert_chain(certificate_file.name, private_key_file.name)
        server_hostname = (
            self._settings.iso_tls_server_hostname or self._settings.iso_host
        )
        return context.wrap_socket(connection, server_hostname=server_hostname)


def _recv_exact(sock: socket.socket, size: int) -> bytes:
    chunks: list[bytes] = []
    remaining = size
    while remaining > 0:
        chunk = sock.recv(remaining)
        if not chunk:
            raise ConnectionError("Conexión cerrada por el procesador")
        chunks.append(chunk)
        remaining -= len(chunk)
    return b"".join(chunks)


def _invalid_authorization() -> AuthorizationResult:
    return AuthorizationResult(
        status=AuthorizationStatus.FAILED,
        response_code="96",
        user_message="Respuesta ISO inválida",
    )


def _invalid_balance() -> BalanceResult:
    return BalanceResult(
        status=AuthorizationStatus.FAILED,
        response_code="96",
        user_message="Respuesta ISO inválida",
    )
