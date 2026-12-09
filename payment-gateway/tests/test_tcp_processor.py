from unittest.mock import MagicMock, patch

import pytest

from config.settings import Settings
from domain.authorization import AuthorizationStatus, AuthorizeCommand, VoidCommand
from domain.balance import BalanceCommand
from domain.exceptions import ProcessorUnavailable, ProcessorUnreachable
from domain.reversal import ReversalStatus, ReverseCommand
from infrastructure.iso.packer import IsoMessage, pack_iso, set_present
from infrastructure.iso.tcp_processor import TcpIsoProcessor


def _cmd() -> AuthorizeCommand:
    return AuthorizeCommand(
        product_code="993",
        amount_minor=100,
        card_number="4111111111111111",
        terminal_id="TERM0001",
        merchant_code="012502",
        stan="000001",
        ticket_number="00000001",
    )


def _void_cmd() -> VoidCommand:
    return VoidCommand(
        product_code="993",
        amount_minor=100,
        card_number="4111111111111111",
        terminal_id="TERM0001",
        merchant_code="012502",
        stan="000002",
        original_ticket="00000001",
        void_ticket="000002",
    )


def _reverse_cmd() -> ReverseCommand:
    return ReverseCommand(
        product_code="993",
        amount_minor=100,
        card_number="4111111111111111",
        expiration_date="1228",
        terminal_id="TERM0001",
        merchant_code="012502",
        original_stan="000001",
        original_ticket="00000001",
        reversal_stan="000009",
    )


def _approved_response_frame() -> bytes:
    iso = IsoMessage(
        tpdu="6000030000",
        mtype="0210",
        respcode_39="00",
        authid_38="AUTH01",
        retrefnum_37="123456789012",
        systracenum_11="000001",
    )
    set_present(iso, 11, 37, 38, 39)
    return pack_iso(iso)


def test_tcp_processor_maps_approved_response() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    frame = _approved_response_frame()

    with patch("infrastructure.iso.tcp_processor.socket.create_connection") as conn:
        sock = MagicMock()
        conn.return_value.__enter__.return_value = sock
        sock.recv.side_effect = [frame[:2], frame[2:]]
        result = processor.authorize(_cmd())

    assert result.status == AuthorizationStatus.APPROVED
    assert result.auth_id == "AUTH01"
    sock.sendall.assert_called_once()


def test_tcp_processor_failed_on_bad_response() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    with patch("infrastructure.iso.tcp_processor.socket.create_connection") as conn:
        sock = MagicMock()
        conn.return_value.__enter__.return_value = sock
        sock.recv.side_effect = [b"\x00\x02", b"\xff\xff"]
        result = processor.authorize(_cmd())
    assert result.status == AuthorizationStatus.FAILED


def test_tcp_processor_void_maps_approved_response() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    frame = _approved_response_frame()

    with patch("infrastructure.iso.tcp_processor.socket.create_connection") as conn:
        sock = MagicMock()
        conn.return_value.__enter__.return_value = sock
        sock.recv.side_effect = [frame[:2], frame[2:]]
        result = processor.void(_void_cmd())

    assert result.status == AuthorizationStatus.APPROVED
    sock.sendall.assert_called_once()


def test_tcp_processor_void_failed_on_bad_response() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    with patch("infrastructure.iso.tcp_processor.socket.create_connection") as conn:
        sock = MagicMock()
        conn.return_value.__enter__.return_value = sock
        sock.recv.side_effect = [b"\x00\x02", b"\xff\xff"]
        result = processor.void(_void_cmd())
    assert result.status == AuthorizationStatus.FAILED
    assert result.response_code == "96"


def test_tcp_processor_raises_unreachable_on_connect_error() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    with (
        patch(
            "infrastructure.iso.tcp_processor.socket.create_connection",
            side_effect=TimeoutError(),
        ),
        pytest.raises(ProcessorUnreachable),
    ):
        processor.authorize(_cmd())


def test_tcp_processor_raises_unavailable_on_read_timeout() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    sock = MagicMock()
    sock.recv.side_effect = TimeoutError()
    with (
        patch(
            "infrastructure.iso.tcp_processor.socket.create_connection"
        ) as conn,
        pytest.raises(ProcessorUnavailable) as exc_info,
    ):
        conn.return_value.__enter__.return_value = sock
        processor.authorize(_cmd())
    assert not isinstance(exc_info.value, ProcessorUnreachable)


def test_recv_exact_raises_on_closed_socket() -> None:
    from infrastructure.iso.tcp_processor import _recv_exact

    sock = MagicMock()
    sock.recv.return_value = b""
    with pytest.raises(ConnectionError):
        _recv_exact(sock, 4)


def test_dependencies_select_tcp() -> None:
    from infrastructure.iso.mock_processor import MockIsoProcessor
    from infrastructure.iso.tcp_processor import TcpIsoProcessor as Tcp
    from presentation.dependencies import get_iso_processor

    mock = get_iso_processor(Settings(iso_transport="mock"))
    tcp = get_iso_processor(Settings(iso_transport="tcp"))
    assert isinstance(mock, MockIsoProcessor)
    assert isinstance(tcp, Tcp)


def _balance_cmd() -> BalanceCommand:
    return BalanceCommand(
        product_code="993",
        card_number="4111111111111111",
        terminal_id="TERM0001",
        merchant_code="012502",
        stan="000003",
    )


def _balance_response_frame() -> bytes:
    iso = IsoMessage(
        tpdu="6000030000",
        mtype="0110",
        respcode_39="00",
        amount_4="000000010000",
        systracenum_11="000003",
    )
    set_present(iso, 4, 11, 39)
    return pack_iso(iso)


def _short_merchant_balance_response(merchant: str = "012502") -> bytes:
    iso = IsoMessage(
        tpdu="6000040000",
        mtype="0110",
        procode_3="310000",
        amount_4="000000010000",
        systracenum_11="000003",
        timetrx_12="123456",
        datetrx_13="1204",
        nii_24="0004",
        retrefnum_37="123456789012",
        authid_38="123456",
        respcode_39="00",
        termid_41="TERM0001",
        merchid_42=merchant.ljust(15),
        currcode_49="993",
        field_59="041226123456",
    )
    set_present(iso, 3, 4, 11, 12, 13, 24, 37, 38, 39, 41, 42, 49, 59)
    frame = pack_iso(iso)
    offset = frame.index(merchant.encode() + b" " * 9) + 6
    shortened = frame[:offset] + frame[offset + 9 :]
    return (len(shortened) - 2).to_bytes(2, "big") + shortened[2:]


def _short_merchant_financial_response(
    *,
    mtype: str = "0210",
    merchant: str = "012502",
    stan: str = "000001",
    terminal: str = "TERM0001",
    procode: str = "000000",
    response_code: str = "00",
) -> bytes:
    iso = IsoMessage(
        tpdu="6000040000",
        mtype=mtype,
        procode_3=procode,
        systracenum_11=stan,
        timetrx_12="123456",
        datetrx_13="1208",
        nii_24="0004",
        retrefnum_37="123456789012",
        authid_38="123456",
        respcode_39=response_code,
        termid_41=terminal,
        merchid_42=merchant.ljust(15),
        field_59="081226123456",
    )
    set_present(iso, 3, 11, 12, 13, 24, 37, 38, 39, 41, 42, 59)
    frame = pack_iso(iso)
    offset = frame.index(merchant.encode() + b" " * 9) + 6
    shortened = frame[:offset] + frame[offset + 9 :]
    return (len(shortened) - 2).to_bytes(2, "big") + shortened[2:]


@pytest.mark.parametrize(
    ("response_code", "expected"),
    [("00", AuthorizationStatus.APPROVED), ("05", AuthorizationStatus.DECLINED)],
)
def test_sale_short_merchant_preserves_processor_result(
    response_code: str, expected: AuthorizationStatus
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    frame = _short_merchant_financial_response(response_code=response_code)
    with patch.object(processor, "_exchange", return_value=frame):
        result = processor.authorize(_cmd())
    assert result.status == expected
    assert result.response_code == response_code


def test_void_short_merchant_maps_response() -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    frame = _short_merchant_financial_response(procode="020000", stan="000002")
    with patch.object(processor, "_exchange", return_value=frame):
        result = processor.void(_void_cmd())
    assert result.status == AuthorizationStatus.APPROVED


@pytest.mark.parametrize(
    ("response_code", "expected"),
    [
        ("00", ReversalStatus.REVERSED_CONFIRMED),
        ("05", ReversalStatus.PROCESSOR_DECLINED),
    ],
)
def test_reversal_short_merchant_preserves_processor_result(
    response_code: str, expected: ReversalStatus
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    frame = _short_merchant_financial_response(
        mtype="0410", response_code=response_code
    )
    with patch.object(processor, "_exchange", return_value=frame):
        result = processor.reverse(_reverse_cmd())
    assert result.status == expected
    assert result.response_code == response_code


@pytest.mark.parametrize(
    "overrides",
    [
        {"merchant": "999999"},
        {"mtype": "0410"},
        {"stan": "000099"},
        {"terminal": "TERM0002"},
        {"procode": "020000"},
    ],
)
def test_sale_rejects_short_response_that_does_not_match_request(
    overrides: dict[str, str],
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    frame = _short_merchant_financial_response(**overrides)
    with patch.object(processor, "_exchange", return_value=frame):
        result = processor.authorize(_cmd())
    assert result.status == AuthorizationStatus.FAILED
    assert result.response_code == "96"


@pytest.mark.parametrize(
    "overrides",
    [
        {"merchant": "999999"},
        {"mtype": "0210"},
        {"stan": "000009"},
        {"terminal": "TERM0002"},
        {"procode": "020000"},
    ],
)
def test_reversal_rejects_short_response_that_does_not_match_original(
    overrides: dict[str, str],
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    frame = _short_merchant_financial_response(**({"mtype": "0410"} | overrides))
    with patch.object(processor, "_exchange", return_value=frame):
        result = processor.reverse(_reverse_cmd())
    assert result.status == ReversalStatus.INDETERMINATE
    assert result.response_code == "96"


@pytest.mark.parametrize(
    ("merchant", "expected"),
    [("012502", AuthorizationStatus.APPROVED), ("999999", AuthorizationStatus.FAILED)],
)
def test_balance_response_with_short_merchant_requires_matching_request(
    merchant: str, expected: AuthorizationStatus
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    frame = _short_merchant_balance_response(merchant)
    with patch.object(processor, "_exchange", return_value=frame):
        result = processor.balance(_balance_cmd())
    assert result.status == expected
    if expected == AuthorizationStatus.APPROVED:
        assert result.available_balance_minor == 10000


def test_tcp_processor_balance_maps_approved_response() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    frame = _balance_response_frame()

    with patch("infrastructure.iso.tcp_processor.socket.create_connection") as conn:
        sock = MagicMock()
        conn.return_value.__enter__.return_value = sock
        sock.recv.side_effect = [frame[:2], frame[2:]]
        result = processor.balance(_balance_cmd())

    assert result.status == AuthorizationStatus.APPROVED
    assert result.available_balance_minor == 10000
    sock.sendall.assert_called_once()


def test_tcp_processor_balance_failed_on_bad_response() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    with patch("infrastructure.iso.tcp_processor.socket.create_connection") as conn:
        sock = MagicMock()
        conn.return_value.__enter__.return_value = sock
        sock.recv.side_effect = [b"\x00\x02", b"\xff\xff"]
        result = processor.balance(_balance_cmd())
    assert result.status == AuthorizationStatus.FAILED
    assert result.response_code == "96"


def test_tcp_processor_balance_raises_unreachable_on_connect_error() -> None:
    settings = Settings(iso_transport="tcp")
    processor = TcpIsoProcessor(settings)
    with (
        patch(
            "infrastructure.iso.tcp_processor.socket.create_connection",
            side_effect=TimeoutError(),
        ),
        pytest.raises(ProcessorUnreachable),
    ):
        processor.balance(_balance_cmd())
