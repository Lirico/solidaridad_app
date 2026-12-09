import pytest
from pydantic import ValidationError

from config.settings import Settings, ensure_explicit_transport
from domain.balance import BalanceCommand
from infrastructure.iso.message_builder import build_balance_request
from infrastructure.iso.packer import pack_iso, unpack_iso


@pytest.mark.parametrize(
    ("environment", "tpdu", "nii"),
    [
        ("dev", "6000080000", "0008"),
        ("qa", "6000090000", "0009"),
        ("prod", "6000040000", "0004"),
    ],
)
def test_environment_selects_wire_values(environment: str, tpdu: str, nii: str) -> None:
    settings = Settings(_env_file=None, iso_environment=environment)
    command = BalanceCommand(
        product_code="993",
        card_number="6063007014007403",
        terminal_id="TERM0001",
        merchant_code="012502",
        stan="000001",
        expiration_date="1228",
    )
    message = unpack_iso(pack_iso(build_balance_request(command, settings)))
    assert message.tpdu == tpdu
    assert message.nii_24 == nii


def test_environment_is_required_for_startup(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("ISO_ENVIRONMENT", raising=False)
    settings = Settings(_env_file=None, iso_transport="tcp")
    with pytest.raises(ValueError, match="ISO_ENVIRONMENT"):
        ensure_explicit_transport(settings)


@pytest.mark.parametrize("environment", ["", "production", "local", "unknown"])
def test_invalid_environment_is_rejected(environment: str) -> None:
    with pytest.raises(ValidationError, match="ISO_ENVIRONMENT"):
        Settings(_env_file=None, iso_environment=environment)


def test_old_environment_variables_do_not_override_mapping(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("ISO_TPDU", "6000030000")
    monkeypatch.setenv("ISO_NII", "0003")
    settings = Settings(_env_file=None, iso_environment=" QA ")
    assert settings.iso_tpdu == "6000090000"
    assert settings.iso_nii == "0009"
