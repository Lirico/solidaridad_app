from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import APIRouter, FastAPI, HTTPException, Request, status
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from config.settings import Settings, get_settings
from presentation import create_router
from presentation.m2m import accepts_integration_key


def _validation_message(exc: RequestValidationError) -> str:
    errors = exc.errors()
    if not errors:
        return "Datos de entrada inválidos"
    first = errors[0]
    loc = first.get("loc", ())
    field = next(
        (str(part) for part in reversed(loc) if part not in {"body", "query", "path"}),
        None,
    )
    msg = str(first.get("msg", "Datos de entrada inválidos"))
    if field:
        return f"{field}: {msg}"
    return msg


def _http_exception_message(exc: HTTPException) -> str:
    detail = exc.detail
    if isinstance(detail, str):
        return detail
    if isinstance(detail, dict) and "message" in detail:
        return str(detail["message"])
    return str(detail)


def create_app(router: APIRouter, *, settings: Settings | None = None) -> FastAPI:
    @asynccontextmanager
    async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
        settings or get_settings()
        yield

    app = FastAPI(title="Solidaridad Payment Gateway", lifespan=lifespan)
    @app.middleware("http")
    async def require_integration_key(request: Request, call_next: object) -> object:
        runtime_settings = settings or get_settings()
        if (
            request.url.path.startswith("/v1/")
            and runtime_settings.gateway_m2m_integration_secret
        ):
            supplied_key = request.headers.get("X-Solidaridad-Integration-Key", "")
            if not accepts_integration_key(
                supplied_key,
                current_key=runtime_settings.gateway_m2m_integration_secret,
                previous_key=runtime_settings.gateway_m2m_previous_integration_secret,
            ):
                return JSONResponse(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    content={"message": "Integración no autorizada"},
                )
        return await call_next(request)  # type: ignore[misc,no-any-return]

    app.include_router(router)

    @app.exception_handler(RequestValidationError)
    async def validation_exception_handler(
        _request: Request,
        exc: RequestValidationError,
    ) -> JSONResponse:
        return JSONResponse(
            status_code=status.HTTP_400_BAD_REQUEST,
            content={"message": _validation_message(exc)},
        )

    @app.exception_handler(HTTPException)
    async def http_exception_handler(
        _request: Request,
        exc: HTTPException,
    ) -> JSONResponse:
        return JSONResponse(
            status_code=exc.status_code,
            content={"message": _http_exception_message(exc)},
            headers=exc.headers,
        )

    return app


router = create_router()
app = create_app(router)


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="127.0.0.1", port=8001, reload=True)
