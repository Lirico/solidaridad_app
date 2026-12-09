import pytest
from pydantic import ValidationError

from config import Settings


def test_business_timezone_defaults_to_argentina() -> None:
    assert Settings().business_timezone == "America/Argentina/Buenos_Aires"


def test_recovery_worker_is_enabled_by_default() -> None:
    assert Settings().embedded_recovery_worker_enabled is True


def test_business_timezone_rejects_unknown_zone() -> None:
    with pytest.raises(ValidationError, match="zona IANA válida"):
        Settings(business_timezone="America/No_Existe")


def test_database_connection_url_uses_component_secrets_when_present() -> None:
    settings = Settings(
        database_url="postgresql+psycopg://local/local",
        database_host="db.internal",
        database_port=5432,
        database_name="solidaridad",
        database_user="api",
        database_password="secret value",
    )

    assert (
        settings.database_connection_url
        == "postgresql+psycopg://api:secret value@db.internal:5432/solidaridad"
    )


def test_database_connection_url_keeps_the_local_url_without_components() -> None:
    settings = Settings(database_url="postgresql+psycopg://local/local")

    assert settings.database_connection_url == "postgresql+psycopg://local/local"
