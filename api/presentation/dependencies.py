"""FastAPI dependency injection wiring."""

from collections.abc import Generator
from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Annotated
from zoneinfo import ZoneInfo

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from application.auth.change_password import ChangePassword
from application.auth.login_rate_limit import LoginRateLimit
from application.auth.login_user import LoginUser
from application.auth.logout_user import LogoutUser
from application.auth.token_service import TokenService
from application.payments.check_balance import CheckBalance
from application.payments.close_batch import CloseBatch
from application.payments.create_transaction import CreateTransaction
from application.payments.get_transaction_status import GetTransactionStatus
from application.payments.get_void_operation import GetVoidOperation
from application.payments.list_transactions import ListTransactions
from application.payments.void_transaction import VoidTransaction
from config import Settings, get_settings
from infrastructure.payments.http_gateway import HttpPaymentGateway
from persistence.database import get_db as _get_db
from persistence.repositories.installation_repository import InstallationRepository
from persistence.repositories.login_attempt_repository import LoginAttemptRepository
from persistence.repositories.payment_processing_config_repository import (
    PaymentProcessingConfigRepository,
)
from persistence.repositories.processor_job_repository import ProcessorJobRepository
from persistence.repositories.transaction_repository import TransactionRepository
from persistence.repositories.user_repository import UserRepository
from persistence.repositories.void_operation_repository import VoidOperationRepository

_bearer_scheme = HTTPBearer(auto_error=False)


def _as_utc_seconds(value: datetime) -> datetime:
    if value.tzinfo is None:
        value = value.replace(tzinfo=UTC)
    return value.astimezone(UTC).replace(microsecond=0)


def _issued_at(value: object) -> datetime | None:
    if isinstance(value, datetime):
        return _as_utc_seconds(value)
    if isinstance(value, int | float):
        return datetime.fromtimestamp(value, UTC).replace(microsecond=0)
    return None


@dataclass(frozen=True, slots=True)
class CurrentUser:
    user_id: int
    email: str
    installation_id: str


def get_settings_dep() -> Settings:
    return get_settings()


def get_db() -> Generator[Session, None, None]:
    yield from _get_db()


def get_token_service(
    settings: Annotated[Settings, Depends(get_settings_dep)],
) -> TokenService:
    return TokenService(settings)


def get_login_user(
    db: Annotated[Session, Depends(get_db)],
    tokens: Annotated[TokenService, Depends(get_token_service)],
) -> LoginUser:
    return LoginUser(
        session=db,
        users=UserRepository(db),
        installations=InstallationRepository(db),
        tokens=tokens,
    )


def get_change_password(
    db: Annotated[Session, Depends(get_db)],
    tokens: Annotated[TokenService, Depends(get_token_service)],
) -> ChangePassword:
    return ChangePassword(
        session=db,
        users=UserRepository(db),
        tokens=tokens,
    )


def get_logout_user(
    db: Annotated[Session, Depends(get_db)],
) -> LogoutUser:
    return LogoutUser(session=db, users=UserRepository(db))


def get_login_rate_limit(
    db: Annotated[Session, Depends(get_db)],
    settings: Annotated[Settings, Depends(get_settings_dep)],
) -> LoginRateLimit:
    return LoginRateLimit(
        session=db,
        attempts=LoginAttemptRepository(db),
        settings=settings,
    )


def get_payment_gateway(
    settings: Annotated[Settings, Depends(get_settings_dep)],
) -> HttpPaymentGateway:
    return HttpPaymentGateway(
        base_url=settings.payment_gateway_url,
        timeout_seconds=settings.payment_gateway_timeout_seconds,
        integration_key=settings.payment_gateway_integration_key,
    )


def get_list_transactions(
    db: Annotated[Session, Depends(get_db)],
) -> ListTransactions:
    return ListTransactions(
        transactions=TransactionRepository(db),
    )


def get_transaction_status(
    db: Annotated[Session, Depends(get_db)],
) -> GetTransactionStatus:
    return GetTransactionStatus(
        transactions=TransactionRepository(db),
        jobs=ProcessorJobRepository(db),
    )


def get_void_operation(
    db: Annotated[Session, Depends(get_db)],
) -> GetVoidOperation:
    return GetVoidOperation(
        transactions=TransactionRepository(db),
        void_operations=VoidOperationRepository(db),
    )


def get_close_batch(
    db: Annotated[Session, Depends(get_db)],
) -> CloseBatch:
    return CloseBatch(
        session=db,
        transactions=TransactionRepository(db),
    )


def get_create_transaction(
    db: Annotated[Session, Depends(get_db)],
    gateway: Annotated[HttpPaymentGateway, Depends(get_payment_gateway)],
    settings: Annotated[Settings, Depends(get_settings_dep)],
) -> CreateTransaction:
    return CreateTransaction(
        session=db,
        transactions=TransactionRepository(db),
        installations=InstallationRepository(db),
        gateway=gateway,
        configs=PaymentProcessingConfigRepository(db),
        jobs=ProcessorJobRepository(db),
        business_timezone=ZoneInfo(settings.business_timezone),
    )


def get_void_transaction(
    db: Annotated[Session, Depends(get_db)],
    gateway: Annotated[HttpPaymentGateway, Depends(get_payment_gateway)],
) -> VoidTransaction:
    return VoidTransaction(
        session=db,
        transactions=TransactionRepository(db),
        void_operations=VoidOperationRepository(db),
        gateway=gateway,
    )


def get_check_balance(
    db: Annotated[Session, Depends(get_db)],
    gateway: Annotated[HttpPaymentGateway, Depends(get_payment_gateway)],
) -> CheckBalance:
    return CheckBalance(
        installations=InstallationRepository(db),
        gateway=gateway,
        users=UserRepository(db),
    )


def get_current_user(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(_bearer_scheme),
    ],
    tokens: Annotated[TokenService, Depends(get_token_service)],
    db: Annotated[Session, Depends(get_db)],
) -> CurrentUser:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Autenticación requerida",
            headers={"WWW-Authenticate": "Bearer"},
        )

    try:
        payload = tokens.verify(credentials.credentials)
    except jwt.PyJWTError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        ) from exc

    sub = payload.get("sub")
    email = payload.get("email")
    installation_id = payload.get("installation_id")
    if not isinstance(sub, str) or not sub:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not isinstance(installation_id, str) or not installation_id.strip():
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not isinstance(email, str) or not email:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        )

    try:
        user_id = int(sub)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        ) from exc

    user = UserRepository(db).get_by_id(user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        )

    issued_at = _issued_at(payload.get("iat"))
    revoked_at = user.sessions_revoked_at
    if issued_at is None or (
        revoked_at is not None and issued_at <= _as_utc_seconds(revoked_at)
    ):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido o expirado",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return CurrentUser(
        user_id=user.id,
        email=email,
        installation_id=installation_id.strip(),
    )
