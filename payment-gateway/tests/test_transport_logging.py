import logging
import ssl
from unittest.mock import MagicMock, patch

import pytest

from config.settings import Settings
from domain.balance import BalanceCommand
from domain.exceptions import ProcessorUnavailable, ProcessorUnreachable
from infrastructure.iso.tcp_processor import TcpIsoProcessor


@pytest.fixture
def balance_command() -> BalanceCommand:
    return BalanceCommand(
        product_code="993",
        card_number="6063007014007403",
        terminal_id="TERM0001",
        merchant_code="012502",
        stan="000003",
    )


def test_tls_failure_logs_safe_reason_and_keeps_unavailable_response(
    balance_command: BalanceCommand, caplog: pytest.LogCaptureFixture
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp", iso_tls_enabled=True))
    error = ssl.SSLError(1, "sensitive 6063007014007403 and private-key")
    error.reason = "SSLV3_ALERT_HANDSHAKE_FAILURE"
    with (
        caplog.at_level(logging.ERROR),
        patch("infrastructure.iso.tcp_processor.socket.create_connection") as connect,
        patch.object(processor, "_wrap_tls", side_effect=error),
        pytest.raises(ProcessorUnavailable),
    ):
        connect.return_value.__enter__.return_value = MagicMock()
        processor.balance(balance_command)
    assert "stage=tls mti=0100 error_type=SSLError" in caplog.text
    assert "tls_reason=SSLV3_ALERT_HANDSHAKE_FAILURE" in caplog.text
    assert "6063007014007403" not in caplog.text
    assert "private-key" not in caplog.text


@pytest.mark.parametrize(
    ("failure", "stage"),
    [
        ("connect", "connect"),
        ("send", "send"),
        ("header", "read_header"),
        ("body", "read_body"),
    ],
)
def test_network_failure_identifies_stage_without_logging_data(
    balance_command: BalanceCommand,
    caplog: pytest.LogCaptureFixture,
    failure: str,
    stage: str,
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp"))
    error = TimeoutError("6063007014007403 secret")
    sock = MagicMock()
    if failure == "send":
        sock.sendall.side_effect = error
    elif failure == "header":
        sock.recv.side_effect = error
    elif failure == "body":
        sock.recv.side_effect = [b"\x00\x01", error]
    with (
        caplog.at_level(logging.ERROR),
        patch("infrastructure.iso.tcp_processor.socket.create_connection") as connect,
        pytest.raises(
            ProcessorUnreachable if failure == "connect" else ProcessorUnavailable
        ),
    ):
        if failure == "connect":
            connect.side_effect = error
        else:
            connect.return_value.__enter__.return_value = sock
        processor.balance(balance_command)
    assert f"stage={stage} mti=0100 error_type=TimeoutError" in caplog.text
    assert "6063007014007403" not in caplog.text
    assert "secret" not in caplog.text


def test_untrusted_ssl_reason_is_not_logged(
    balance_command: BalanceCommand, caplog: pytest.LogCaptureFixture
) -> None:
    processor = TcpIsoProcessor(Settings(iso_transport="tcp", iso_tls_enabled=True))
    error = ssl.SSLError("error")
    error.reason = "PAN_6063007014007403"
    with (
        caplog.at_level(logging.ERROR),
        patch("infrastructure.iso.tcp_processor.socket.create_connection") as connect,
        patch.object(processor, "_wrap_tls", side_effect=error),
        pytest.raises(ProcessorUnavailable),
    ):
        connect.return_value.__enter__.return_value = MagicMock()
        processor.balance(balance_command)
    assert "tls_reason=None" in caplog.text
    assert "6063007014007403" not in caplog.text
