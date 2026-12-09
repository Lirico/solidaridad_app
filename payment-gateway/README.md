# Solidaridad Payment Gateway

Adaptador HTTP → ISO8583 hacia el autorizador (`authkig`). Sin contexto de clientes ni persistencia propia.

## Requirements

- Python 3.12
- [`uv`](https://github.com/astral-sh/uv)
- Opcional: `payment_processor` levantado si `ISO_TRANSPORT=tcp`

## Local setup

Para levantar el backend local completo, incluido `authkig`, usar `make dev`
desde la raíz del monorepo. El flujo manual del gateway es:

```bash
cp .env.example .env
make install
make run
```

Gateway: `http://127.0.0.1:8001`

El transporte no tiene un default operativo: `ISO_TRANSPORT` debe estar
definido explícitamente o el gateway no arranca. `.env.example` configura el
desarrollo aislado con:

```env
APP_ENV=local
ISO_TRANSPORT=mock
ISO_ENVIRONMENT=dev
```

El transporte `mock` no necesita el procesador y solo está permitido con
`APP_ENV=local`. Cualquier otro valor, incluido uno vacío, se rechaza al
arrancar.

### Contra el procesador real (local)

```bash
# desde la raíz del monorepo
make processor-up

# en payment-gateway/.env
ISO_TRANSPORT=tcp
ISO_HOST=127.0.0.1
ISO_PORT=4452
```

La dupla fija por ambiente es `dev` → `6000080000` / `0008`,
`qa` → `6000090000` / `0009`, `prod` → `6000040000` / `0004`
(TPDU / DE24). Las variables antiguas `ISO_TPDU` e `ISO_NII` ya no
configuran el mensaje. Confirmar con el procesador los valores de homologación
y desarrollo antes de enviar operaciones. Cada instancia debe mantener su
ambiente fijo, incluso durante la recuperación de operaciones pendientes.

### Endpoints

- `GET /ping` → `{"status": "ok"}`
- `POST /v1/authorize` → autorización compra (ver [docs/gateway-plan.md](docs/gateway-plan.md))
- `POST /v1/reverse` → intento único de reverso técnico `0400`; distingue
  `NOT_SENT` (`503`) de `INDETERMINATE` (`502`)

### Diagnóstico ISO

Los fallos de transporte se registran con la etapa (`connect`, `tls`, `send`,
`read_header` o `read_body`), MTI, tipo de excepción, `errno` y, si existe,
`tls_reason` filtrado. Por ejemplo: `stage=tls mti=0100 error_type=SSLError`
`tls_reason=SSLV3_ALERT_HANDSHAKE_FAILURE`. No se registran el mensaje de la
excepción, datos de tarjeta, mensaje ISO ni certificados.

### Useful Make targets

| Target | Acción |
|--------|--------|
| `make install` | `uv sync` |
| `make run` | Uvicorn `:8001` con reload |
| `make run HOST=0.0.0.0` | Uvicorn accesible desde emulador/LAN |
| `make lint` | Ruff check |
| `make lint-fix` | Ruff fix + format |
| `make typecheck` | mypy |
| `make test` | pytest |
| `make check` | lint + typecheck + coverage |

### Environment variables

| Variable | Purpose | Local example |
|----------|---------|---------------|
| `APP_ENV` | Environment | `local` |
| `ISO_TIMEZONE` | Zona IANA usada en DE12/DE13 | `America/Argentina/Buenos_Aires` |
| `ISO_TRANSPORT` | Obligatorio: `mock` o `tcp`; `mock` solo con `APP_ENV=local` | `mock` |
| `ISO_HOST` | authkig host | `127.0.0.1` |
| `ISO_PORT` | authkig port | `4452` |
| `ISO_CONNECT_TIMEOUT_SECONDS` | TCP connect timeout | `5` |
| `ISO_READ_TIMEOUT_SECONDS` | TCP read timeout | `30` |
| `ISO_ENVIRONMENT` | Obligatorio: `dev`, `qa` (homologación) o `prod`; selecciona TPDU y DE24 | `dev` |
| `ISO_PROCESSING_CODE` | DE3 | `000000` |
| `ISO_POS_ENTRY_MODE` | DE22 | `012` |
| `ISO_POS_CONDITION_CODE` | DE25 | `00` |

Agent checklist: [AGENTS.md](AGENTS.md).

## Architecture

```
payment-gateway/
├── main.py
├── config/                 # Settings / env
├── presentation/           # HTTP
│   ├── router.py
│   ├── controllers/
│   ├── schemas/
│   └── dependencies.py
├── application/            # Use cases + ports
│   └── payments/
├── domain/                 # Entities / exceptions
├── infrastructure/         # ISO packer, mock, TCP
│   └── iso/
├── docs/
├── .env.example
└── Makefile
```
