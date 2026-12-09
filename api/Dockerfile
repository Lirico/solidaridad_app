FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy

WORKDIR /app

COPY api/pyproject.toml api/uv.lock ./
COPY packages/catalog /packages/catalog

RUN apt-get update \
    && apt-get install --yes --no-install-recommends postgresql-client tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir uv==0.9.28 \
    && uv sync --frozen --no-dev --no-install-project

COPY api/ ./

RUN uv sync --frozen --no-dev

EXPOSE 8000

CMD ["/app/.venv/bin/uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
