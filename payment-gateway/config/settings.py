from functools import lru_cache
from typing import Self
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import PrivateAttr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

# Destinos internos informados por el procesador, detrás del enrutador;
# el gateway se conecta al host y puerto del enrutador, no a estas direcciones.
# dev: 192.168.0.16:4452; qa (homologación): 192.168.1.221:4455.
# prod: 192.168.100.6:4452 para MTI 0100/0200/0300/0400/0800;
#       192.168.100.6:4453 para MTI 0500.
_ISO_ENVIRONMENTS = {
    "dev": ("6000080000", "0008"),
    "qa": ("6000090000", "0009"),
    "prod": ("6000040000", "0004"),
}

_ALLOWED_TRANSPORTS = frozenset({"mock", "tcp"})


class TransportNotConfiguredError(RuntimeError):
    """ISO_TRANSPORT quedó en el default del código."""


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "local"
    gateway_m2m_integration_secret: str | None = None
    gateway_m2m_previous_integration_secret: str | None = None
    iso_timezone: str = "America/Argentina/Buenos_Aires"
    iso_transport: str = "mock"
    iso_host: str = "127.0.0.1"
    iso_port: int = 4452
    iso_connect_timeout_seconds: float = 5.0
    iso_read_timeout_seconds: float = 30.0
    iso_tls_enabled: bool = False
    iso_tls_server_hostname: str | None = None
    iso_tls_client_certificate_pem: str | None = None
    iso_tls_client_private_key_pem: str | None = None
    iso_environment: str | None = None
    iso_processing_code: str = "000000"
    iso_pos_entry_mode: str = "012"
    iso_pos_condition_code: str = "00"
    _explicit_fields: set[str] = PrivateAttr(default_factory=set)

    @property
    def iso_tpdu(self) -> str:
        return _ISO_ENVIRONMENTS[self._selected_iso_environment()][0]

    @property
    def iso_nii(self) -> str:
        return _ISO_ENVIRONMENTS[self._selected_iso_environment()][1]

    def _selected_iso_environment(self) -> str:
        if self.iso_environment is None:
            raise ValueError("ISO_ENVIRONMENT debe estar configurado")
        return self.iso_environment

    @field_validator("iso_environment")
    @classmethod
    def validate_iso_environment(cls, value: str | None) -> str | None:
        if value is None:
            return None
        value = value.strip().lower()
        if value not in _ISO_ENVIRONMENTS:
            raise ValueError("ISO_ENVIRONMENT debe ser dev, qa o prod")
        return value

    @field_validator("iso_timezone")
    @classmethod
    def validate_iso_timezone(cls, value: str) -> str:
        try:
            ZoneInfo(value)
        except ZoneInfoNotFoundError as exc:
            raise ValueError("iso_timezone debe ser una zona IANA válida") from exc
        return value

    @model_validator(mode="after")
    def validate_iso_transport(self) -> Self:
        explicit = set(self.model_fields_set)
        transport = self.iso_transport.strip().lower()
        env = self.app_env.strip().lower()
        if transport not in _ALLOWED_TRANSPORTS:
            raise ValueError("ISO_TRANSPORT debe ser mock o tcp")
        if transport == "mock" and env != "local":
            raise ValueError("ISO_TRANSPORT=mock solo se permite con APP_ENV=local")
        self._explicit_fields = explicit
        self.iso_transport = transport
        self.app_env = env
        return self


def ensure_explicit_transport(settings: Settings) -> Settings:
    if "iso_transport" not in settings._explicit_fields:
        raise TransportNotConfiguredError(
            "ISO_TRANSPORT no está definido. "
            "El gateway no arranca con el mock implícito."
        )
    if settings.iso_environment is None:
        raise ValueError("ISO_ENVIRONMENT debe estar configurado: dev, qa o prod")
    return settings


@lru_cache
def get_settings() -> Settings:
    return ensure_explicit_transport(Settings())
