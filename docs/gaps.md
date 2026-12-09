# Gaps — App Solidaridad

Inventario de brechas entre el [alcance](alcance.md) y el estado del
repositorio. **Actualizar este documento en cada cambio implementado** (ver
`AGENTS.md` en la raíz).

Última revisión: 2026-12-09 (sincronización entre repositorios)

> ✅ **Sincronización 2026-12-09:** se incorporaron protección M2M y
> correcciones ISO del repositorio `solidaridad` hasta
> `33a73c0`. Se preserva el procesador legacy propio de este repositorio:
> su validación DE42 para VeriFone difiere de la del repo AWS, al igual que
> su script de compilación. Los resultados de despliegue descritos abajo
> corresponden al entorno del repositorio `solidaridad`. La infraestructura
> CDK se mantiene únicamente en ese repositorio.


> **2026-12-08 — Venta y reversa con comercio corto:** en la prueba de
> `OP-261208-00000001`, el procesador registró respuesta `00` para la venta y
> el reverso, pero el gateway rechazó ambas tramas como inválidas. La venta
> quedó `PENDING` y el reverso en `MANUAL_REVIEW`; el cupón del procesador
> figura marcado `0400`. La variante DE42 de seis bytes, antes aceptada solo
> para saldo, se amplía en el gateway a venta, anulación y reverso, exigiendo
> coincidencia de MTI, comercio, STAN, terminal y código de proceso. No se
> reenvió la operación ni se cambió su estado. La versión `6b97e40` fue
> desplegada con pipeline exitosa; API y gateway quedaron estables y `/ping`
> respondió 200. Pendiente: validar funcionalmente venta y reverso, y
> conciliar el caso mediante un procedimiento auditado. También
> se observó una fecha de terminal de 2018 en el cupón: investigar su efecto
> en cierres sin asumir que causó el fallo ISO.

> ✅ **Integración 2026-12-06:** incorporados cambios del `master` de
> `solidaridad_app` hasta `7c139cc`: VHQ, etiquetas de producto y controles
> CORS y del mock de banda; se conservan las adaptaciones AWS y M2M.
> Validación: `make -C api check` (391 pruebas, cobertura 93,94 %),
> 4 pruebas del catálogo, 225 pruebas Flutter y `flutter analyze` sin errores.
> Pendientes la validación de VHQ y la compilación/instalación en terminal real.

> **2026-12-04 — Consulta de saldo contra desarrollo:** se alinearon comercio
> `999999`, terminal `05000001` y vigencia de la tarjeta de prueba en la DB del
> procesador, y se registró la instalación en la API. La API pública alcanzó
> el procesador, pero respondió `FAILED`: cuatro respuestas ISO con DE42 de
> seis bytes fueron rechazadas por el gateway y otra devolvió código `19`.
> El gateway ahora admite el comercio corto en respuestas de saldo solo si
> coincide con el solicitado. Validación local: `make check` (144 tests) y
> cinco consultas aprobadas, secuenciales y en paralelo, contra `0.16` mediante
> SSH. La versión de saldo se desplegó en `8654cdc`; la API pública respondió
> `APPROVED` con cinco productos usando un token temporal, sin probar login.
> Pendiente: observar si vuelve a producirse el código `19`.

> ✅ **Integración 2026-11-19:** incorporados los cambios locales de `solidaridad_app`
> hasta `1ac50d7` (master de GitHub, árbol idéntico a `c76f659`), incluidos
> los tickets de saldo y cierre y el catálogo por sesión. Pendiente validar la
> impresión en una terminal V660P.
> **2026-12-03 — Cierre forzado legacy:** `payment_processor/legacy/bin/compile.sh desa`
> compila `cierre_lote_kig` y `acumulator_kig` junto al autorizador; el
> playbook contempla su instalación junto con la configuración existente. Compilación
> comprobada localmente y en `192.168.0.16`, sin ejecutar cierres. Pendiente:
> validar en ambiente real, verificar programación y zona horaria, PHP,
> destinatarios de avisos y dependencias del acumulador; no se configuró cron.

> ✅ **Integración 2026-11-12:** incorporado `8361a47` de `solidaridad_app`;
> se conservan las adaptaciones de AWS y autenticación interna M2M. El control
> de credenciales usa la URL efectiva armada con secretos de RDS; pruebas en
> `api/tests/test_lab_secrets.py` cubren tanto secretos válidos como los de
> laboratorio. Antes del despliegue debe verificarse que el JWT de AWS tenga
> al menos 32 caracteres y los clientes release usen una URL HTTPS explícita.

> ✅ **Integración 2026-11-10:** sincronizados los cambios de `solidaridad_app`
> hasta `12d38e0`. El worker queda activo por defecto, sujeto a revisión del
> despliegue; las migraciones `0016`–`0018` y la compatibilidad con el
> procesador real requieren validación operativa. Las imágenes de API y gateway
> instalan `tzdata` para garantizar la zona horaria configurada. En PostgreSQL
> aislado se aplicaron todas las migraciones y pasaron las 3 pruebas de carreras.

> ✅ **Integración 2026-11-06:** incorporados los cambios de `solidaridad_app`
> hasta `4e6e646`, salvo sus modificaciones de `payment_processor/legacy/` y
> su bitácora: aquí sigue vigente la política de inmutabilidad. El procesador
> en el repositorio AWS toma el comercio de la terminal sin validar DE42;
> este repositorio conserva la versión restaurada que valida DE42 para VeriFone.
> Las migraciones `0014` y `0015` requieren asignar un comercio a cada usuario
> entre ambas; el arranque automático `upgrade head` de AWS debe prepararse
> antes de desplegar. Evidencia: migraciones y configuración de ECS en
> la configuración ECS de `cdk/lib/stacks/api-stack.ts` en `solidaridad`.

> ✅ **Integración 2026-11-02:** incorporado el estado `f01de5b` de
> `solidaridad_app` desde la base `a6ac953`, preservando la configuración de
> producción y la autenticación M2M también para el worker de reversos. Las
> migraciones `0008`–`0013` y la activación gradual del worker requieren
> despliegue y validación operativa; en esa versión el worker estaba deshabilitado
> por defecto (cambió en la integración del 2026-11-10).

> ✅ **Último cambio (2026-10-25, API desplegada en producción):** la API está
> publicada en `https://api.tarjetasolidaridad.com.ar` sobre ALB HTTPS, con una
> tarea ECS Fargate privada healthy y RDS PostgreSQL privado en la VPC compartida
> `10.64.16.0/20`. El pipeline de producción finalizó correctamente; CloudFormation
> quedó `CREATE_COMPLETE`, el target del ALB quedó healthy y la verificación externa
> `GET /ping` devolvió `{"status":"ok"}`. Los secretos JWT y M2M se resuelven por
> sus ARNs completos (incluido el sufijo de Secrets Manager), y Alembic maneja
> contraseñas URL-escapadas de RDS. Tras el primer deploy sano, RDS vuelve a tener
> protección contra borrado. El health check de ALB/ECS sigue usando `/ping`, sin
> consultar PostgreSQL, para no ciclar tareas ante una caída de base. Quedan sólo
> las altas SQL productivas manuales y la prueba funcional ISO end-to-end.

> ✅ **Cambio anterior (2026-10-24, deploy de API preparado):** CDK incorpora
> `ApiStack` en la VPC existente `10.64.16.0/20`: ALB público HTTPS, API ECS
> privada, RDS PostgreSQL privado, secretos JWT/M2M, alarmas CloudWatch y reglas
> de security group API → gateway/RDS. El health check de ALB/ECS usa `/ping`
> sin consultar PostgreSQL para no ciclar tareas ante una caída de base. API y
> gateway implementan el header M2M con clave actual/anterior; `/register` no
> se publica en producción. **Pendiente de despliegue:** cargar parámetros DNS,
> adaptar el secreto M2M al JSON `current`/`previous`, ejecutar pipeline,
> altas SQL reales y pruebas end-to-end.

> ✅ **Último cambio (2026-10-24, secretos mTLS de Araucaria):** el certificado
> y la clave privada validados fueron cargados directamente en los secretos
> productivos de AWS, fuera de CDK y Git. En `solidaridad`, `cdk/.gitignore` excluye archivos
> `.crt` y `.key` locales. El gateway todavía no los consume; ver G-P1-04.

> ✅ **Cambio anterior (2026-10-23, migración de salida de conectores):** la
> Elastic IP fija existente fue reasociada al fck-nat de la VPC central
> `Production` (`10.64.16.0/20`) y el stage de red inicial se retiró. Se
> conserva la misma IP de salida para el allowlist on-premise. Permanecen el
> namespace privado `integrations.internal` y los contenedores de Secrets
> Manager vacíos para mTLS; aún no se despliegan ECS, ECR, el servicio Cloud
> Map ni los valores de secretos. Ver G-P1-04.

> ✅ **2026-12-05 — datos de laboratorio y etiquetas de producto (H6, H7, H9):**
> El mock de banda requiere `USE_MSR_MOCK` y un build de debug o profile. El
> release excluye el fixture y rechaza una lectura con el flag activo
> (`mobile/lib/psdk/psdk_bridge.dart`, `mobile/test/psdk_msr_source_test.dart`,
> G-P0-06). Se verificó la ausencia de los datos del fixture y la presencia
> del bloqueo en los binarios Dart compilados con el flag activo para
> `armeabi-v7a`, `arm64-v8a` y `x86_64`. El armado del APK sigue bloqueado
> por G-P0-24. Los ítems del historial y del cierre publican `product_label`
> desde el catálogo. Mobile muestra esa etiqueta en el historial y, ante una
> respuesta anterior, usa el código del producto
> (`api/tests/test_transactions_http.py`, `mobile/test/receipt_defaults_test.dart`,
> G-P0-04). El resumen de cierre conserva las unidades de G-P2-10.
> `payment_processor/.env.example` deja vacíos el host, usuario y contraseña
> de desarrollo. `make seed-refresh` requiere esos valores en el entorno o
> en el `.env` local.

> ✅ **2026-11-18 — unidades exclusivamente desde catálogo (G-P2-10):**
> Se descartó la conversión provisional a kg: no existía contrato para convertir
> granel de `m3` a kg y sumar productos heterogéneos no aportaba una magnitud
> confirmada. `GET /v1/products` vuelve a publicar sólo código, etiqueta y unidad.
> Mobile eliminó `batchKgPerUnit`, `kg_per_unit` y los totales en kg; saldo y
> cierre muestran la cantidad por producto en `unidades` o `m3`, respetan el
> orden/etiqueta/unidad publicados y rechazan códigos ausentes del catálogo.
> Mobile inicializa un `ProductCatalogStore` después de login/restore, lo
> refresca cada 15 minutos, hace carga diferida ante cualquier acceso previo a
> la inicialización y conserva el último catálogo válido ante fallos transitorios.
> El store se limpia al cerrar o cambiar la sesión. Evidencia:
> `mobile/lib/features/{sales/data/product_catalog_store.dart,sales/domain/
> sale_model.dart,balance,batch_close}` y tests de store, sesión, saldo,
> impresión y cierre. **2026-11-18:** un `401` del refresh también invalida la
> sesión durante estados transitorios como el cambio de contraseña, y una
> respuesta tardía de esa operación no puede restaurar la sesión invalidada.
> El store notifica cada catálogo válido nuevo y el formulario de venta abierto
> reconcilia su selección, etiqueta y unidad sin exigir reabrir la pantalla.
> La cobertura incluye concurrencia, cambio de token con requests en vuelo,
> recuperación tras fallo inicial, catálogo vacío, timers, restauración sin
> sesión y propagación de errores hacia el cierre de lote.

> **2026-11-12 — sesión y comercio entre reinicios (G-P0-20):** el access
> token incluye `exp` a 90 días. Mobile guarda usuario, token, cambio de
> contraseña pendiente y comercio en el almacenamiento seguro y los restaura
> al abrir la app mientras siga vigente. Si `exp` ya venció, no restaura. Un
> 401 borra la sesión y vuelve al login; un fallo de red conserva el comercio.

> ✅ **2026-11-12 — secretos de laboratorio (G-P0-23):** la API no arranca si
> `APP_ENV` no está definido, si el valor no es un ambiente conocido, o si fuera
> de `local` el JWT es el de laboratorio o tiene menos de 32 caracteres, o si
> usuario y contraseña de `DATABASE_URL` son los de laboratorio. Compose exige
> `POSTGRES_PASSWORD` y los gates E2E fijan `APP_ENV=local`. Evidencia:
> `api/config/settings.py`, `api/tests/test_lab_secrets.py`,
> `api/docker-compose.yml` y `Makefile`.

> ✅ **2026-11-12 — URL de API segura en release (G-P0-09 / G-P0-10 /
> G-P1-05):** un build release ya no cae al loopback del emulador cuando falta
> `API_BASE_URL`. Exige una URL HTTPS con autoridad y host, sin credenciales,
> query ni fragmento; normaliza barras finales y bloquea el arranque antes de
> crear repositorios si la configuración falta o es inválida. El manifest
> principal dejó de habilitar cleartext: debug/profile lo habilitan para el
> laboratorio y release lo prohíbe con Network Security Configuration.
> Evidencia: `mobile/lib/core/config/api_config.dart`, overlays Android en
> `mobile/android/app/src/{debug,profile,release}` y
> `mobile/test/api_config_{test,startup_test,manifest_test}.dart`.

> ✅ **2026-11-10 — timeouts independientes, worker activo y carreras reales
> (G-P1-09):** la migración `20261110_0018` reemplaza el timeout compartido por
> `authorization_budget_seconds`, `stale_pending_authorization_seconds` y
> `reversal_processing_timeout_seconds`, manteniendo
> `reversal_grace_seconds` como reloj separado. El worker embebido queda
> habilitado por defecto y puede apagarse explícitamente para mantenimiento o
> tests. La matriz `api/tests/postgresql/test_recovery_concurrency.py` se
> ejecutó contra PostgreSQL 16 migrada a `head`: dos watchdogs, resultado tardío
> contra enqueue/cancelación y precedencia de un reverso confirmado, 3 pruebas
> OK. El análisis temporal fue consolidado en la documentación oficial y se
> eliminó `docs/revision-pr-65-temporal.md`.

> ✅ **2026-11-10 — timeout de venta y continuidad operativa (G-P1-02 / RA-14):**
> la pantalla de procesamiento ya no ofrece una salida manual, oculta el menú
> de usuario y bloquea el back de Android. Tras 30 segundos de polling, la
> operación conserva su estado `PENDING`, avisa que no debe repetirse y que se
> puede consultar en el historial; **NUEVA VENTA** libera el flujo activo sin
> descartar esa operación. Una venta independiente genera otra
> `Idempotency-Key` y está permitida aunque haya recuperaciones pendientes. El
> cierre de lote continúa rechazándose mientras algún resultado pueda cambiar.
> Evidencia: `mobile/lib/features/sales/presentation/{cubit,screens,widgets}` y
> `mobile/test/{sales_polling_test,terminal_layout_test}.dart`.

> ✅ **2026-11-10 — gracia previa al reverso automático (G-P1-09):** la API ya
> no deja un job `REVERSE` ambiguo disponible inmediatamente. La migración
> `20261110_0016` agrega `reversal_grace_seconds` (45 s por defecto) y
> `authorization_last_attempt_at`; tanto los resultados `INDETERMINATE` como el
> watchdog de requests interrumpidos esperan desde el último intento antes de
> habilitar el `0400`. Es una mitigación explícita del legacy, no una garantía
> de ausencia de carrera: el procesador no permite consultar/cancelar un `0200`
> ni garantiza su tiempo máximo. Evidencia: `api/tests/{test_create_transaction,
> test_enqueue_stale_pending_reversals,test_reversal_job_worker,
> test_reversal_grace_migration}.py`.
>
> ✅ **2026-11-10 — cancelación de reverso todavía no enviado (G-P1-09):** si
> el `0200` obtiene un resultado definitivo después de que el watchdog creó el
> job, pero antes de enviar el `0400`, el job pasa a `CANCELLED` con motivo
> `AUTHORIZATION_RESOLVED_BEFORE_REVERSAL`. La resolución de la venta y la
> cancelación se confirman juntas; el worker también vuelve a comprobar el
> estado definitivo antes de llamar al gateway. Evidencia:
> `api/tests/{test_create_transaction,test_processor_job_repository,
> test_reversal_job_worker,test_recovery_end_to_end,
> test_cancelled_reversal_migration}.py`.

> **2026-11-06 — ciclo compartido PSDK (G-P0-06 y G-P0-07):** el bridge
> conserva la instancia y espera los eventos de inicialización y cierre; la
> cancelación solicita `abort()` y espera el retorno de MSR. El arranque del
> lector y de la impresora se reintenta hasta tres veces. Una venta aprobada
> sigue imprimiendo original y copia. No se reenvía automáticamente una
> impresión ya ejecutada. Pendiente: validar desconexión, suspensión,
> concurrencia y cancelación en V660P con PSDK 4.1.0-sdi.


> ✅ **Último cambio (2026-10-22, catálogo de respuestas):** la API traduce
> los DE39 del catálogo del cliente al mismo registro de la app antes de
> persistir y responder `user_message`. `00` responde «Aprobada»; códigos como
> `14`, `65`, `77` y `89` conservan su descripción del catálogo, y los códigos
> no listados conservan «Pago rechazado». La anulación aprobada sigue
> respondiendo «Anulación aprobada». Evidencia:
> `api/application/payments/response_messages.py`,
> `api/tests/test_response_messages.py` y `make -C api check`.

> ✅ **Cobertura de integración HTTP (2026-10-15):** se agregó el gate
> `make -C api integ-test`, parametrizable con `API_BASE_URL` y
> `INTEGRATION_GATEWAY_CONTROL_URL`. Ejecuta solicitudes contra una API ya
> levantada, PostgreSQL migrado y un gateway HTTP controlado, cubriendo auth,
> catálogo, ventas, idempotencia/concurrencia, PENDING, anulación, cierre de
> lote y saldo. No sustituye la matriz determinista de workers ni prueba contra
> un ambiente productivo. Evidencia:
> `api/tests/integration/test_api_http_integration.py` y
> `api/tests/integration/gateway_stub.py`.
> Durante su primera ejecución contra PostgreSQL real se detectó y corrigió la
> constraint que impedía persistir un evento `GATEWAY_RESULT` con outcome de
> autorización. La migración `20261015_0012` permite dicho outcome sin número
> de intento, que sigue siendo obligatorio únicamente para
> `AUTHORIZATION_ATTEMPT`.

> ✅ **Gate E2E local aislado (2026-11-07):** `make e2e-test` recrea una
> PostgreSQL dedicada (`solidaridad-e2e`, puerto 5435) y el volumen MySQL local
> del procesador en cada corrida; luego migra y carga el seed de API, instala
> tarjetas versionadas con saldo, sin saldo, sin producto y ausente, y ejecuta
> el recorrido API → gateway HTTP → ISO8583 TCP → autorizador C → MySQL. El
> gate no usa stubs ni comparte datos con la base de desarrollo. Los escenarios
> de fallas de red continúan en el gateway HTTP programable, porque no son
> deterministas contra el autorizador. Evidencia: `Makefile`,
> `api/docker-compose.e2e.yml`,
> `payment_processor/utils/demo/integration_fixtures.sql` y
> `api/tests/integration/test_local_processor_http_integration.py`.

> ✅ **Cobertura E2E funcional completa (2026-11-07):** el gate contra el
> procesador local ahora cubre health, autenticación (incluido cambio de
> clave), autorización, acceso protegido, comercio, catálogo, validaciones,
> idempotencia, consulta/listado de ventas, anulación, cierre de lote y saldo,
> además de las respuestas de negocio del autorizador. Las tarjetas mutables
> tienen fixtures exclusivos por caso (idempotencia, anulación y cierre),
> instalados por cada reset. Evidencia:
> `api/tests/integration/test_local_processor_http_integration.py` y
> `payment_processor/utils/demo/integration_fixtures.sql`.

> ✅ **Comando unificado de verificación local (2026-11-07):**
> `make test-all` ejecuta los checks de catálogo, API y gateway y termina con
> los dos gates de integración: `make integ-test` en un entorno temporal con
> gateway programable para timeout/reintento/ambigüedad, y `make e2e-test`
> contra el procesador local real. Evidencia: `Makefile` y `README.md`.

> ✅ **Último cambio (2026-10-15, RA-17):** la matriz determinista completa
> prueba autorización, reverso, reintentos, pérdida de respuesta, crash,
> timeout y reclamo concurrente entre workers. El rollout por canary, rollback
> sin borrar jobs y conciliación posterior quedaron documentados; el worker
> queda activado por defecto desde 2026-11-10 y puede desactivarse explícitamente
> en las réplicas fuera de un canary. La activación real sigue requiriendo la
> aprobación y ejecución de Operaciones/Riesgo en cada ambiente. Evidencia:
> `api/tests/test_recovery_end_to_end.py`,
> `docs/rollout-recuperacion-reversos.md` y `make -C api check`.

> ✅ **Último cambio (2026-10-14, RA-15):** cuando la API proyecta
> `PENDING / UNDER_REVIEW`, mobile detiene el polling, muestra un handoff de
> verificación con casa central y no lo presenta como rechazo. Imprime un
> comprobante específico con referencia, fecha/hora, comercio, terminal,
> importe y PAN enmascarado, más la advertencia de no cobrar nuevamente. La
> operación permanece en historial para consulta manual y el botón **NUEVA
> VENTA** libera una venta independiente que genera otra `Idempotency-Key`.
> Evidencia: `mobile/test/{sales_polling_test,receipt_formatter_test}.dart`,
> `flutter analyze` (3 informes preexistentes) y `flutter test`.

> ✅ **Decisión (2026-10-14, RA-12):** casa central consultará por ahora los
> casos de recuperación mediante SQL operativo de solo lectura; no se incorpora
> rol, provisionamiento ni endpoint administrativo en la API. Las consultas de
> operación deben aplicar mínimo privilegio y no seleccionar PAN completo ni
> vencimiento. Las acciones de resolución auditada y el reintento manual quedan
> diferidos hasta que exista una herramienta administrativa. Ver G-P1-09.

> ✅ **Último cambio (2026-10-14, RA-11):** la API ejecuta la recuperación
> durable dentro de cada proceso FastAPI mediante un thread dedicado iniciado y
> detenido por el lifespan. Cada vuelta abre y cierra su propia sesión de DB y
> cliente HTTP, ejecuta el reverso y el monitor de `PROCESSING` abandonado, y
> usa el intervalo persistido. El apagado evita reclamar trabajo nuevo y espera
> un período de gracia por el job en curso; un error fatal degrada
> `GET /health/ready` con estado, última iteración y error sanitizado, sin
> quedar silencioso. El flag `EMBEDDED_RECOVERY_WORKER_ENABLED` queda
> activado por defecto desde 2026-11-10 y admite desactivación explícita. Cada
> worker Uvicorn tiene un loop propio y `--reload`
> reinicia ese loop; los claims durables con `SKIP LOCKED` impiden duplicar
> jobs. Evidencia: pruebas de lifecycle, shutdown, fallo fatal, sesiones por
> vuelta y `make -C api check` (287 pruebas, 93.83% de cobertura). Pendiente:
> resolución por casa central (RA-12). Ver G-P1-09.

> ✅ **Último cambio (2026-10-14, RA-10):** la API detecta un job
> `PROCESSING` que alcanza `reversal_processing_timeout_seconds` y lo mueve, con
> `FOR UPDATE SKIP LOCKED`, a `MANUAL_REVIEW` sin reenviarlo al procesador.
> La migración `20261014_0011` incorpora alertas durables `OPEN`, únicas por
> job y causa; los timeouts, agotamientos, rechazos permanentes, ambigüedades
> e inconsistencias que requieren revisión abren el caso y emiten un evento
> operativo sanitizado. Las pruebas cubren el límite exacto, monitores
> concurrentes, deduplicación, migración y finalización tardía. Su
> calendarización/lifespan se incorporó en RA-11. Ver G-P1-09.

> ✅ **Último cambio (2026-10-13, RA-04):** la API incorpora la cola durable
> `processor_jobs` y la política persistida `payment_processing_config`, con
> constraints de estados, unicidad, reclamo y valores operativos. La migración
> crea la fila `default`; repositorios y dominio permiten crear y consultar
> jobs y rechazan transiciones inválidas. Todavía no existe ningún loop ni
> request que ejecute esos trabajos. Ver G-P1-09.

> ✅ **Último cambio (2026-10-13, RA-03):** la API persiste PAN, vencimiento,
> outcome técnico y cantidad de intentos antes de autorizar. La huella
> idempotente usa el PAN normalizado completo; CVV no se persiste. PAN y
> vencimiento quedan fuera de respuestas, eventos y `repr`. Las filas
> históricas permanecen no recuperables, con datos de recuperación nulos. Ver
> G-P1-09 y G-P1-15.

> ✅ **Último cambio (2026-10-06, errores de formulario en vivo):** los
> mensajes rojos de los inputs ya no quedan fijos después del primer envío.
> Los formularios de login, registro, cambio de contraseña, nueva operación,
> ingreso manual de venta, ingreso manual de saldo y anulación usan
> `AutovalidateMode.onUserInteraction`. Al corregir un campo se revalida el
> formulario: el error desaparece si el dato ya es válido y se actualiza si
> sigue siendo inválido, también en validaciones cruzadas como confirmar
> contraseña. El error puede aparecer mientras se escribe, antes de enviar.
> Test en `mobile/test/login_form_validation_test.dart`.

> ✅ **Último cambio (2026-10-05, restauración del contrato legacy):** la
> lectura de banda vuelve a ser solo una forma de completar PAN y vencimiento
> (`YYMM`) en Flutter. API y gateway ya no definen ni propagan `entry_mode` ni
> Track 2; el gateway usa el ISO histórico (`DE22=0012`, DE2 y DE14) para
> ventas y saldo. Se revirtieron las adaptaciones en `auth_mycli.c` que hacían
> que el procesador leyera PAN/vencimiento de campos distintos para banda, así
> como la relajación de la regla de última recarga. La política y bitácora de
> excepciones del C están en `AGENTS.md` y
> `payment_processor/LEGACY_CHANGELOG.md`. Ver G-P0-15 y G-P1-06.

> ✅ **Último cambio (2026-10-06, consulta de saldo completa):** la API despacha
> en paralelo las cinco consultas ISO de saldo (una por producto 993–997). La
> agregación espera el resultado terminal del cliente gateway/ISO —incluidos los
> reintentos que este implemente— y devuelve `FAILED`, sin filas parciales, si
> cualquiera falla técnicamente (`FAILED`, `UNKNOWN` o excepción). El código
> ISO `06` sigue siendo una respuesta de negocio válida y se representa como
> saldo `0.00`. Tests cubren concurrencia y fallos parciales; ver G-P1-14.

> ✅ **Último cambio (2026-09-28, VE-12):** cada `readCard` de
> `PsdkCardReader` libera el PSDK (`cancelReadMsr` → `tearDown`) antes de
> devolver el resultado, y `cancel()` es idempotente por sesión. El `dispose`
> de la pantalla de espera (venta y saldo) solo aborta una lectura todavía en
> curso: si la lectura ya terminó, no vuelve a apagar el SDK. Así la impresión
> y la venta siguiente no chocan con un `tearDown` tardío. `ReceiptPrinter` no
> cambia: inicializa en limpio cuando el lector ya soltó el hardware.
> `flutter analyze` OK y `flutter test` OK en `mobile/` (28 tests; 13 en
> `psdk_card_reader_test.dart`). TC-V-013 y TC-V-018 siguen siendo prueba
> manual en el V660P. Ver G-P0-06 y G-P0-07.
>
> **2026-09-24 (VE-08, traído de master):** la cantidad de una venta no puede
> superar lo que entra en DE4 (12 dígitos, **9.999.999.999,99**). La API lo
> rechaza en `parse_amount`, el gateway en el esquema y en authorize/void, y
> `pack_iso` falla con `IsoPackError` si un campo fijo no tiene su longitud.
> El formulario no acepta más de 10 enteros ni 2 decimales. Ver G-P2-07.


> ✅ **Último cambio (2026-09-28, VE-14):** un fallo al cargar el catálogo o el historial ya no se disfraza de datos. `fetchProducts` y `fetchHistory` lanzan `DataLoadException` (se eliminó el catálogo hardcodeado y la lista vacía ante error). El formulario y el historial muestran un aviso con **REINTENTAR**; si falla una página siguiente, la lista ya cargada se conserva. Los textos de cantidad usan `unit.plural` del catálogo. Ver G-P1-07.


> ✅ **Último cambio (2026-09-30, VE-15):** el vencimiento de la banda se lee
> como los primeros 4 dígitos después del `=` del track2 (`MsrCardData`).
> Antes se exigía que entre `=` y `?` hubiera exactamente 4 caracteres, y la
> banda real trae el service code pegado (`=3012101?`), así que el vencimiento
> salía vacío y la venta se iba sin fecha. Si la pista no trae `=`, esos 4
> dígitos son los que siguen al PAN ya leído (`PAN3012101` → `3012`); si no
> alcanzan, la fecha sigue vacía. Si `tags.expiry` ya viene, ese valor sigue
> teniendo prioridad. El bridge loguea el largo en bytes de la pista y si
> apareció un nibble `D` y su posición, sin PAN ni track. Si ese `=` no deja
> 4 dígitos, se usan los 4 que siguen al PAN. En el V660P (2026-09-30) el
> pase fue `separatorIndex=17 tail=ddddsd`, con `digitsAfterEquals=4` y
> `expiryLen=4`. El 400 de ese cobro fue el mensaje viejo que exigía track2
> en banda; el proceso de la API no tenía cargado VE-01 y se reinició.
> Tests en `mobile/test/msr_card_data_test.dart`. Ver G-P0-06.


> **Último cambio (2026-09-25, VE-09):** la cantidad se valida según la unidad
> del catálogo. Garrafas y tubos exigen un entero (la app lo bloquea en el
> formulario y la API responde «La cantidad debe ser un número entero» antes
> de llamar al procesador). El granel (m³) admite hasta 2 decimales; un tercer
> decimal se rechaza en el formulario. El mapa de DE39 de la API y del gateway
> incluye el código `13` (monto inválido) y los códigos `12`, `17`, `19`, `25`,
> `30`, `89` y `95`. Ver G-P2-07.

> ✅ **Último cambio (2026-09-24, VE-05 motivo en la pantalla de resultado):** el
> rechazo y el fallo técnico ya no muestran el texto fijo ni el código 51. El
> subtítulo y la fila de respuesta usan `userMessage` cuando el servidor lo
> envió. Ver G-P1-11.

> ✅ **Último cambio (2026-09-24, VE-06 mensajes de error de la API):** la app
> leía solo `user_message`. Los 400/409 de venta y anulación responden
> `message`, y ese texto se perdía detrás de «Venta rechazada por la entidad
> emisora» / «Anulación rechazada por la entidad emisora». `apiUserMessage`
> usa `user_message` y, si no viene, `message`. Ver G-P1-12.

> ⚠️ **Historial sustituido (2026-10-05):** la solución provisional basada en
> `entry_mode` quedó retirada. El contrato vigente es PAN + vencimiento `YYMM`,
> sin Track 2, y se describe al inicio de este documento y en G-P1-06.
Última revisión: 2026-11-18 (Comprobante impreso de cierre de lote)

> ✅ **Último cambio (2026-11-18, comprobante impreso de cierre de lote):**
> mobile imprime un ticket único con el `batch_close_id`, la fecha y hora
> persistidas en `closed_at`, y las cantidades por producto en la unidad
> publicada por `/products` (`unidades` o `m3`). Una transacción
> `VOIDED` suma en ventas brutas y resta en anulaciones, de acuerdo con el
> contrato de la API que actualiza la venta original en lugar de crear otra
> operación. Los totales generales conservan sólo conteos de operaciones, sin
> sumar magnitudes heterogéneas. Los reintentos conservan el instante del corte.
> Ver G-P2-10.

> ✅ **Cambio anterior (2026-10-06, Cierre administrativo de lote):** la API
> ahora delimita el lote vigente con `transactions.batch_close_id IS NULL` y
> guarda cada corte en `batch_closes`, sin invocar ni modificar el procesador
> legacy. El cierre persiste las operaciones incluidas, bloquea pagos
> pendientes/ambiguos y prohíbe anulaciones posteriores. El endpoint de
> listado devuelve sólo el lote actual; el endpoint de cierre devuelve el
> comprobante de operaciones que mobile usa para imprimir. El índice parcial de
> PostgreSQL `ix_transactions_terminal_current` contiene solamente las filas
> actuales (`WHERE batch_close_id IS NULL`), por lo que el historial no escanea
> cortes históricos. Ver G-P2-10.

> ✅ **Cambio anterior (2026-09-23, Cierre de Lote sin cierre local):** la pantalla
> **Cierre de Lote** pasó a ser **informativa**: muestra el resumen del lote
> (ventas aprobadas del día, `GET /v1/transactions`) y **no cierra nada**. Se
> retiró el cierre local del prototipo anterior: `BatchCloseCubit.closeBatch()`,
> el corte de sesión (`_lastCloseAt`), la secuencia del Nº de lote
> (`_batchSequence`), el diálogo de confirmación, la pantalla de resultado
> (`batch_close_status_screen.dart` + `batch_close_status_content.dart`) y la ruta
> `AppRoutes.batchCloseStatus`. El botón **CERRAR LOTE** se sigue dibujando como en
> el mockup (visible y habilitado) pero queda **inerte**
> (`BatchCloseScreen._onCloseBatchPending`) y el Nº de lote es una constante
> provisoria (`BatchCloseCubit.provisionalBatchNumber = '000001'`). El repositorio
> ya no filtra por el último cierre: la ventana del lote es siempre el día en
> curso. El **peso por producto** sigue con el mapa local (`batchKgPerUnit`) a la
> espera de confirmar el endpoint del backend que lo expone. Ajuste menor:
> subtítulo del ítem del menú ⋯ "más" → "Resumen del lote actual". Tests: se
> quitaron los casos del corte local y del resultado del cierre, y se agregó el de
> botón inerte (`flutter analyze` sin issues; `flutter test` OK, 50 tests).
> `docs/alcance.md` actualizado y gap **G-P2-10** reescrito. El repositorio además
> **deduplica por Nº de operación** al paginar (una venta nueva entre páginas podía
> contarse dos veces y inflar el conteo y los kg).

> ✅ **Último cambio (2026-09-22, pantalla de Cierre de Lote):** se implementó en
> mobile la pantalla **Cierre de Lote** del mockup del cliente, adaptada al patrón
> visual vigente (`AppHeader` 64dp + `AppSheetPanel` + `AppBottomNavBar`); el
> header naranja con `star_cluster` + "SOLIDARIDAD" y la barra de 5 ítems del
> mockup **no** se reintrodujeron (duplicaban lo acordado en G-P2-06). Se habilitó
> el ítem **Cerrar Lote** del menú "⋯ Más" (`MoreMenuOption.batchClose` →
> `AppRoutes.batchClose`), que antes estaba deshabilitado ("Próximamente").
> Feature nueva `mobile/lib/features/batch_close/**`: modelo + agregador
> (`BatchSummary.fromOperations`: ventas **aprobadas** del día, o posteriores al
> último cierre local, con cantidad y kg por producto), repositorio (pagina
> `GET /v1/transactions` con corte temprano por ventana y **sin** fallback
> silencioso: 401 → sesión expirada, timeout/socket/HTTP → error visible con
> REINTENTAR, evitando repetir G-P1-07), cubit/estado, contenido
> (`batch_close_content.dart`: resumen + "Ventas por Producto" con lista
> scrollable y botón fijo, para entrar en 360×720 sin desbordar) y pantalla de
> resultado del cierre (`batch_close_status_*`). Nuevo formateador
> `mobile/lib/core/formatters/quantity_formatter.dart` (miles `.` y decimales `,`,
> sin agregar `intl`) y 2 colores de estado en `core/theme/app_colors.dart`. Tests:
> 27 nuevos (`batch_close_summary_test.dart` 8, `batch_close_repository_test.dart`
> 9, `batch_close_content_test.dart` 7, `quantity_formatter_test.dart` 3) más la
> actualización de `more_menu_overlay_test.dart` ("Cerrar Lote" ya no está
> deshabilitado). `flutter analyze` sin issues y `flutter test` OK (52 tests).
> **Limitación declarada:** el cierre es local (no hay ISO `0500`), el Nº de lote y
> el corte viven en memoria de la app y el total se muestra en **kg** porque la API
> no publica importe/precio: ver el gap nuevo **G-P2-10**. `docs/alcance.md`
> actualizado.


> ✅ **Último cambio (2026-11-09, cobro directo en todos los medios):** ingreso
> manual y banda preparan la venta, generan una única `Idempotency-Key`, envían
> el cobro y abren **Procesando Transacción** sin pantalla de confirmación. Se
> eliminaron `SaleReviewScreen`, `SaleReviewContent` y `AppRoutes.saleReview`;
> la guarda de doble toque del formulario manual evita regenerar la clave. QR
> continúa fuera del MVP y cualquier medio futuro debe usar el mismo flujo
> directo. Evidencia: `mobile/test/sale_direct_charge_test.dart` cubre manual,
> doble toque y banda. `flutter analyze --no-pub`, `flutter test --no-pub` (130
> tests) y `flutter build apk --debug --no-pub` OK. Ver G-P1-02 y G-P2-01.

> ✅ **Último cambio (2026-09-28, VE-11):** `SaleStatusScreen` ya no asume
> `PaymentResult.approved` cuando la ruta no trae un `OperationModel`. Muestra
> «No hay datos de la operación disponibles» y hace `maybePop`. Cubierto por
> `mobile/test/sale_status_screen_test.dart`. El ciclo del PSDK (VE-12) sigue
> abierto en G-P2-09.


> ✅ **Último cambio (2026-10-09, refactor del lector MSR):** se extrajo el ciclo
> delicado del PSDK Verifone a un servicio compartido,
> `mobile/lib/psdk/psdk_card_reader.dart` (`PsdkCardReader`), para eliminar la
> duplicación casi literal entre `sale_waiting_for_card_screen.dart` (184 líneas)
> y `balance_waiting_for_card_screen.dart` (163 líneas), que era un riesgo de
> desincronización de fixes críticos entre venta y saldo. El servicio expone
> `ensureReady()` (espera de `sdiReady` con guard de race-condition vía
> `getStatus` + stream), `readCard()` (initialize → ready → `readMsr` → parseo,
> con resultado tipado `CardReadSuccess`/`CardReadFailure`) y `cancel()`
> (`cancelReadMsr` → `tearDown`, en ese orden). Se preservan los fixes previos:
> éxito por `hasClearData`, guardas `mounted`/`_disposed`, normalización de PAN
> + vencimiento y el mock `USE_MSR_MOCK`. `ReceiptPrinter` también consume
> `ensureReady(initializeIfNeeded: true)`, eliminando la tercera copia de la
> espera de `sdiReady`. `MsrCardData` se movió de
> `mobile/lib/features/sales/domain/` a `mobile/lib/psdk/msr_card_data.dart`.
> Nuevo `mobile/test/psdk_card_reader_test.dart` (9 casos con `MockPsdkBridge` de
> mocktail). `flutter analyze` OK y `flutter test` OK (24 tests). Ver G-P0-06.

> ✅ **Último cambio (2026-10-09, refactor del menú "⋯ Más"):** `MoreMenu`
> (`mobile/lib/core/widgets/more_menu.dart`) dejó de ser un widget que navega:
> ahora es UI pura (no importa `AppRoutes`) y `MoreMenu.show` devuelve la opción
> elegida como `Future<MoreMenuOption?>`, con `enum MoreMenuOption { balance,
> salesHistory }` y `null` = panel cerrado (CERRAR, toque fuera o barrier). La
> navegación se movió al llamador `HeaderMenuButton`
> (`mobile/lib/core/widgets/header_menu_button.dart`), que mapea la opción a
> `AppRoutes.balanceCaptureMode` / `AppRoutes.salesHistory` con un `switch`
> exhaustivo y hace el `pushNamed` con guard `context.mounted`. Los tres
> callbacks que se propagaban por `_MoreMenuOverlay`/`_MoreMenuSheet`
> (`onClose`, `onBalanceSelected`, `onHistorySelected`) se colapsaron en un
> único `ValueChanged<MoreMenuOption?> onSelected`. Sin cambio de comportamiento
> visible (mismo panel, mismas opciones, mismos cierres); único consumidor de
> `show`: `HeaderMenuButton`. `dart format` sin cambios, `flutter analyze` OK y
> `flutter test` OK (24 tests, incluye `mobile/test/more_menu_overlay_test.dart`).
> Ver G-P2-06.

> ✅ **Último cambio (2026-09-09, Consultar saldo):** se implementó la consulta de
> saldo end-to-end sin tocar el procesador (usa su `consulta_saldo`/MTI `0100`
> existente). Gateway: `POST /v1/balance` (construye `0100`, DE3 `310000`, lee el
> saldo de DE4 y los productos de DE63) con `BalanceCommand`/`BalanceResult` y
> `make check` OK. API: `POST /v1/balance` (sin producto en body) despacha en
> paralelo el catálogo (993–997), agrega una fila por producto y lista con `0.00` los que
> responden `06` (sin saldo asignado); `make check` OK. Mobile: se habilitó la
> opción "Consultar saldo" del menú "⋯ Más" (antes deshabilitada) y se agregó el
> flujo completo con la misma visual que la venta (captura Tarjeta/Ingreso manual
> → confirmación → procesando → resultado con tabla **Producto | Cantidad**).
> `flutter analyze` OK y `flutter test` OK.

> ✅ **Último cambio (2026-03-09, integración con master / PR #19):** la rama se
> actualizó a master, que ya incluía el fix de la pantalla de resultado (G-P1-13). Se
> conservó la compactación validada en el V660P (ícono 100→64, títulos con
> `maxLines`/elipsis, paddings y espaciados menores en `sale_status_content.dart`)
> aplicada sobre el patrón de esta rama (`AppHeader` 64dp + `AppSheetPanel`), que agrega
> `FittedBox` anti-desborde horizontal en las filas del ticket. `sale_status_screen.dart`
> y `void_result_screen.dart` quedan en la versión de esta rama (cabecera compacta +
> panel blanco a sangre completa). `flutter analyze` OK y `flutter test` OK (14 tests).

> ✅ **Último cambio (2026-08-24, fix de UI en pantalla de resultado):** en el V660P la
> pantalla de venta aprobada/anulación mostraba "Bottom overflowed by 79 pixels". Se
> corrigió compactando el layout sin scroll: header 180→120px, se quitó el
> `Transform.translate(0,-20)`, ícono 100→64, espaciados/paddings reducidos y títulos
> con `maxLines`+elipsis. Aplicado a `SaleStatusScreen` y `VoidResultScreen`; al
> integrarse con esta rama quedan sobre el `AppHeader`/`AppSheetPanel` nuevo.
> Ver fila G-P1-13.

> ✅ **Último cambio (2026-03-09, UX "⋯ Más"):** el desplegable chico del botón
> "⋯ Más" (`PopupMenuButton`) se reemplazó por **`MoreMenu`**
> (`mobile/lib/core/widgets/more_menu.dart`): un panel modal transparente que
> replica el cajón blanco de las pantallas operativas (ancho 100%, franja
> naranja 10dp + radio superior 24 vía `AppSheetPanel`, borde pegado a la
> barra inferior — medido desde el botón, que llena los 64dp del menú). La
> cabecera y la barra inferior quedan visibles detrás; se cierra tocando fuera
> (barrier transparente), con CERRAR o eligiendo una opción. Ítems: Consultar
> saldo y Cerrar Lote deshabilitados ("Próximamente") + Historial de ventas
> (navega). El trigger es ahora un `InkWell` en `HeaderMenuButton`. Evidencia:
> `mobile/test/more_menu_overlay_test.dart` (bounds del panel == área del
> cajón en 360×720 ±1px, cierre por CERRAR y por toque fuera). `flutter
> analyze` OK, `flutter test` OK (14 tests). Pendiente verificación visual en
> el V660P real.

> ✅ **Último cambio (2026-03-09, build/demo V660P):** el APK debug para el
> terminal físico se compila **siempre** con
> `--dart-define=API_BASE_URL=http://<IP-PC>:8000/v1`
> (+ `INSTALLATION_ID=05000001`). Sin el define, `ApiConfig` cae a
> `http://10.0.2.2:8000/v1` (alias solo de emulador Android) y el login en el
> V660P devuelve "Tiempo de espera agotado. Verifique su conexión." (timeout de
> 15 s en `AuthRepository`). Verificado: API uvicorn en `0.0.0.0:8000` (PC en
> LAN 192.168.0.4, terminal en 192.168.0.99, misma /24) y desde el device
> `curl http://192.168.0.4:8000/docs` → 200. Queda documentado el comando en
> `docs/demo-transaccion-aprobada.md`. Pendiente ideal (gap): detectar en
> `ApiConfig` la IP del host para dispositivos físicos en vez de depender del
> `--dart-define` manual.

> ✅ **Último cambio (2026-03-09):** unificado el modelo visual de las pantallas
> operativas al patrón de "Seleccioná el modo de pago": **fondo naranja** (igual
> al de la cabecera) + **panel blanco a sangre completa** que arranca 10dp
> debajo del `AppHeader` con **radio superior 24dp** (la franja y la zona que
> recorta la curvatura quedan del color de la cabecera) y termina pegado al
> borde superior de la barra inferior. Se eliminaron las tarjetas flotantes
> blancas con radio 16dp y sombra sobre fondo gris `#F4F6F9` de: "Iniciar Nueva
> Venta", "Confirmar Operación", "Procesando Transacción", "Resultado del
> Cobro", "Ingreso Manual" (tenía hoja pegada arriba pero fondo gris), "Historial
> de Ventas", "Detalle de Comprobante" (el ticket pasa a panel claro `#F8F9FA`
> con borde `#E9ECEF` sobre la hoja blanca), "Anular venta" (el formulario ahora
> vive dentro de la hoja) y "Resultado de la Anulación". "Seleccioná el modo de
> pago" y "Esperando tarjeta" se refactorizaron al nuevo widget compartido
> `mobile/lib/core/widgets/app_sheet_panel.dart` (`AppSheetPanel`), que
> centraliza franja 10dp / radio 24dp / clip antiAlias para que el patrón quede
> en un único punto. Los `Scaffold` **no usan `extendBody`**: la hoja se apoya
> exactamente sobre la barra inferior opaca (no hay contenido literal oculto
> detrás del menú). Login/Registro quedan fuera (conservan `AuthHeader` y card
> con scroll). Evidencia: `mobile/test/terminal_layout_test.dart` actualizado al
> nuevo template (fondo naranja + `AppSheetPanel` + barra inferior) en
> 360×720dp; `flutter analyze` OK y `flutter test` OK (10 tests). Pendiente
> verificación visual en el V660P real.

> ✅ **Último cambio (2026-11-09):** eliminado el overflow vertical/horizontal en las
> pantallas interactivas **sin incorporar scroll** y sin achicar controles (inputs 56,
> botones 60, barra inferior 64). Se reemplazaron las cabeceras custom `Container(180dp)`
> (`SaleFormHeader`, `SalesHistoryHeader`, `SaleReviewHeader` y wrappers equivalentes)
> por un `AppHeader` compartido (AppBar naranja de 64dp con logo en `leading`) que
> absorbe la barra de estado; se quitó el truco `Transform.translate(-20)` de solape
> card/header; y se corrigieron Rows que desbordaban horizontal en 360dp de ancho
> (`ReviewDataRow`, ticket de `SaleStatusContent`, fila de tarjeta de `SaleProcessing`).
> Se eliminaron widgets `*_header.dart` duplicados y las constantes muertas
> `AppSpacing.headerHeight`/`headerTopPadding`. La cabecera 64dp quedó aplicada a
> "Iniciar Nueva Venta", "Confirmar Operación", "Resultado del Cobro", "Procesando
> Cobro" y "Actualizar Contraseña"; en esta última además se eliminó la franja
> naranja residual de 40dp + solape `translate(-20)` que simulaba la cabecera vieja
> y se hizo flexible la fila de título del formulario. Además, el botón central
> **VENTA** de la barra inferior pasó de `ElevatedButton.icon` rectangular (190×48
> con "+") a un **botón circular de 58dp** con icono de carrito arriba del texto
> "VENTA" (20px/10px), contenido dentro del menú de 64dp sin agrandarlo ni
> sobresalir. Colores de marca: **fondo naranja de cabeceras + carrito/"VENTA"
> blancos** (el blanco del menú), también cuando la barra está deshabilitada
> (Procesando) — solo queda inerte. **Login y Registro ya no muestran la barra
> inferior** (eran las únicas sin sesión). Evidencia: nuevo
> `mobile/test/terminal_layout_test.dart` que monta header + tarjeta + barra inferior a
> 720×1440 @2x (360×720dp) y falla ante cualquier overflow (review, estado aprobado,
> anulación, procesando y actualizar contraseña) y verifica que `AppHeader` mida 64dp.
> `flutter analyze` OK, `flutter test` OK (10 tests). Queda
> pendiente verificación visual en el V660P real.

> ✅ **Último cambio (2026-08-16):** robustez y seguridad del flujo MSR en
> `WaitingForCardScreen` (mobile). (1) **Parseo MSR fuera de la pantalla:** se
> creó `mobile/lib/features/sales/domain/msr_card_data.dart` (`MsrCardData` con
> `fromBridge`, `expiryYyMm`) y el mapeo luego renombrado a
> `SalesCubit.prepareSaleFromMsr()`;
> la pantalla ya no parsea `tags`/`msr` ni convierte fechas. (2) **Reintento:**
> botón "REINTENTAR" en `WaitingForCardContent` visible tras error/timeout que
> vuelve a llamar a `_startReading()`. (3) **Cancelación de lectura:** se agregó
> `cancelReadMsr` al bridge Dart (`psdk_bridge.dart`) y Kotlin
> (`PsdkBridge.kt`, flag `readCancelled` que descarta el resultado del worker);
> `dispose()` ahora cancela la lectura antes de `tearDown`. (4) **Mock lab:**
> `PsdkBridge.readMsr` devuelve `PsdkMsrMock.readMsrSuccess` cuando se compila
> con `--dart-define=USE_MSR_MOCK=true`. (5) **Enmascarado PAN en review:**
> `sale_review_content.dart` muestra solo los últimos 4 dígitos. (6) **Logs
> nativos sin datos sensibles:** `logPayload` en `PsdkBridge.kt` redacta
> `pan*`, `track*`, `cardTokenHex`, `responseToString` y `rawResponseHex`
> (`[REDACTED]`). Ver G-P0-06 / G-P1-02.

> ✅ **Último cambio (2026-08-16):** validación de consistencia de `entry_mode` +
> normalización de track2 (DE35). La API valida que `entry_mode` sea solo
> `"012"` (manual) o `"022"` (banda): `022` con vencimiento y sin track2 es
> válido; `022` sin track2 ni vencimiento → 400 (`InvalidEntryMode`), `012` con
> track2 → 400, y cualquier otro valor → 400. Corregido el 2026-09-23 (VE-01):
> la implementación exigía track2 siempre y rechazaba la banda del terminal.
> El gateway normaliza el track2 antes de armar DE35: quita sentinels (`;`/`?`)
> y el separador alternativo `D`, dejando el layout `PAN=EXPIRY` que espera el
> autorizador C (`iso_common.c` / `auth_mycli.c`). Se agregaron tests de
> `build_purchase_request` (manual `012` sin track2, banda `022` con track2
> normalizado y banda `022` sin track2) y de validación de consistencia en
> `test_create_transaction.py`. Se alineó `docs/entry-mode.md` (DE22 lógico
> `022` vs wire `0022`; DE2 siempre + DE35 opcional; no marcar TC como Pass sin
> pytest). `make check` OK en gateway (58 tests, cobertura 98.83%) y API (121
> tests, cobertura 95.11%). Ver G-P1-06.

> ✅ **Último cambio (2026-08-14):** impresión de ticket en la térmica del V660P.
> Se implementó `ReceiptFormatter` (HTML térmico) en
> `mobile/lib/features/sales/domain/receipt_formatter.dart` y la facade
> `ReceiptPrinter` (inicializa el PSDK y llama a `PsdkBridge.printHtml`) en
> `mobile/lib/features/sales/data/receipt_printer.dart`. La impresión es
> **automática al aprobar** la venta (`sale_status_screen.dart`, con estado
> imprimiendo/impreso/error + botón REIMPRIMIR) y se puede **reimprimir desde el
> detalle del historial** (`sale_detail_screen.dart`, botón IMPRIMIR TICKET).
> `flutter analyze` OK. Cierra G-P0-07. Pendiente: verificación física en V660P.

> ✅ **Último cambio previo (2026-08-13):** venta por banda magnética (V660p) siempre
> rechazada pese a tener saldo. **Hallazgo real:** el autorizador devolvía
> código **14** (`TIT_DES_SUP`), que el mapeo de mensajes vigente entonces
> mostraba como «Tarjeta inválida», NO «fondos insuficientes» (51). El log de
> `authkig.log` mostraba `TRACK II DATA: 4606300701400740...`
> (banda) mientras la pantalla leía el PAN correcto `6063007014007403`: el
> track2 (DE35) que devuelve esta terminal trae un PAN distinto al registrado,
> y `getCardNumber()` en `auth_mycli.c` copiaba los primeros 16 chars del
> track2 para `entry_mode='022'`, por lo que `valida_usuario_existe()` no
> encontraba la tarjeta → 14. **Fix en 3 capas:** (1) `getCardNumber()` ahora
> prefiere el PAN (DE2) cuando viene presente y usa el track2 solo si no hay
> DE2 (`auth_mycli.c`); (2) `WaitingForCardScreen` envía PAN + vencimiento con
> `entry_mode='022'` y ya no manda el track2 (DE35); (3) **gateway
> `build_purchase_request` ahora SIEMPRE envía DE2 (PAN) + DE14 y agrega DE35
> (track2) solo si viene, en lugar de enviar DE35 EN LUGAR de DE2**
> (`payment-gateway/infrastructure/iso/message_builder.py`). El punto (3) es
> el que faltaba: con el APK viejo (que sí manda track2) el gateway descartaba
> DE2 y el autorizador caía al track2 → 14. Verificado con curl al gateway
> enviando `track2` (simula APK viejo): `{"status":"APPROVED","response_code":"00",...}`
> y el log muestra `PRIMARY ACCOUNT NUMBER: 6063007014007403` + `TRACK II
> DATA: 4606300701400740...` + `RESPONSE CODE: 00` + `FIELD 63: MONTO A PAGAR
> BENEFICIARIO 400.00` (llegó a `venta_cupon()`). `make check` OK en gateway
> (55 tests, cobertura 98.96%). Ver G-P0-15 / G-P0-18.

> ✅ **Último cambio previo (2026-11-08):** venta por banda magnética rechazada pese a
> tener saldo y sin aparecer en el historial. Causa raíz: al leer por banda
> (`entry_mode='022'`) la app envía `cvv: ''` (la banda no contiene CVV), pero la
> API rechazaba el CVV vacío en dos capas: el schema Pydantic exigía
> `cvv` con `min_length=3` (422) y `create_transaction.py` llamaba
> `_validate_cvv(cvv)` incondicionalmente (400 "CVV inválido"). Como la
> validación fallaba **antes** de `create_pending`, la transacción nunca se
> persistía (no aparecía en el historial) y la app mostraba "Transacción
> Rechazada" aunque la tarjeta tuviera saldo. Fix: `cvv` ahora es opcional en
> `CreateTransactionRequest` y la validación de CVV se omite para
> `entry_mode='022'` (el gateway/procesador no usan CVV). Tests nuevos en
> `test_create_transaction.py` y `test_transactions_http.py`. `make check` OK
> (118 tests, cobertura 95%). Ver G-P0-06 / G-P1-06.

> ✅ **Último cambio (Rama 1 — bridge PSDK):** se portó el bridge Verifone del

> POC al mobile: `PsdkBridge.kt` + canales en `MainActivity.kt`, facade Dart
> `PsdkBridge` + mock `PsdkMsrMock` en `mobile/lib/psdk/`, `.aar`
> PaymentSDK-4.1.0-sdi en `mobile/android/app/libs/`, `minSdk=24` y dependencia
> `.aar` en `build.gradle.kts`, permisos Verifone en `AndroidManifest.xml`.
> Build debug OK. G-P0-06 → `partial` (falta conectar pantallas y gateway).
>
> ✅ **Último cambio previo:** Demo — solo la garrafa de 10 kg (producto 993) se

> aprobaba; los demás productos (994–997) salían rechazados con código 06. Causa
> raíz: el saldo en `sgas_usuario_cta` es **por producto** y los scripts de demo
> (`03_fix_demo.sql`, `recarga.sql`) solo cargaban saldo para `prod_id='993'`.
> Sin fila para un producto, `valida_usuario_producto()` devuelve `TRASN_TYPE_UNK`
> (6) → DE39 `"06"` → gateway `DECLINED`. Se agregó saldo para los 5 productos
> (993–997) en ambas tarjetas de demo (`6063007014007403` y `6063007014007401`).
> Ver G-P0-18.
>
> ✅ **Último cambio previo:** Auth mobile — `change-password` no enviaba el Bearer

> token. El endpoint `POST /v1/auth/change-password` está protegido
> (`get_current_user`); sin `Authorization: Bearer <token>` el backend devolvía
> 401 y la contraseña nunca se actualizaba (seguía entrando con la vieja). Se
> agregó el header en `AuthRepository.changePassword` y el token se pasa desde
> `AuthCubit.changePassword` (`previousUser.token`). Cierra G-P0-02.
>
> ✅ **Último cambio previo:** UX mobile — hora del historial de transacciones en
> zona horaria local. La API guarda `created_at` en UTC y la app la mostraba sin
> convertir, por lo que la hora figuraba adelantada (ej. 17:48 en vez de 15:30
> en Argentina, UTC-3). Se agregó `.toLocal()` al parsear `created_at` en
> `mobile/lib/features/sales/domain/sale_model.dart`. Afecta a
> `sales_history_screen.dart` y `sale_detail_ticket.dart`.

>
> ✅ **Último cambio previo:** UX mobile — montos del historial de transacciones
> sin decimales cuando son enteros. Se creó
> `mobile/lib/core/formatters/amount_formatter.dart` (`formatAmount`) que muestra
> `100` en vez de `100.00` y conserva decimales solo cuando existen (ej. `100.5`).
> Aplicado en `sales_history_screen.dart`, `sale_detail_ticket.dart` y
> `void_card_screen.dart` (reemplazando `toStringAsFixed(2)`).
>
> ✅ **Último cambio previo:** `make -C payment_processor recarga` arreglado en Windows.


> El target usaba `sh -c '...'` con comillas simples (sintaxis POSIX) que
> PowerShell/cmd rompía (`unexpected EOF while looking for matching '`). Se
> reemplazó por `docker exec ... sh -c "MYSQL_PWD=localdev mysql -ukigadmin2
> kigsolidario2"` con credenciales locales de demo, compatible con Windows.
> Ver G-P0-18.
>
> ✅ **Último cambio previo:** UX mobile — botones de atrás/cancelar sin acción
> (header de status/procesando, cancelar en espera de tarjeta, opción
> Tarjeta) y mensajes de error/estado en inglés normalizados a español.
>
> ✅ **Último cambio (2026-08-08):** demo local reproducible sin SQL suelto.
> - Mobile: default `INSTALLATION_ID` = `05000001` (terminal GOBIERNO real del
>   autorizador; `dev-term` provocaba código 89). Ver G-P0-08.
> - `payment_processor/utils/demo/03_fix_demo.sql` montado en
>   `/docker-entrypoint-initdb.d/` (nomenclatura 01/02/03) para cada DB limpia.
> - Recarga de saldo: `make -C payment_processor recarga` aplica
>   `payment_processor/utils/demo/recarga.sql`. Los auxiliares de demo quedan
>   fuera de `docker/mysql`. Guía: `docs/demo-transaccion-aprobada.md`. Ver G-P0-18.

> ✅ **Cambio previo:** tabla append-only `transaction_status_events` en la API
> (CREATED / GATEWAY_RESULT / VOID_RESULT / IDEMPOTENT_HIT). Persistencia
> enganchada en create/update/void e idempotent replay; **sin** exposición
> HTTP todavía.



Leyenda de estado: `open` · `partial` · `done`

---

## Resumen

El backend local (API → gateway → procesador) cubre buena parte del corazón de

autorización ISO. La app Flutter sigue el contrato borrador de estimación
(ingreso manual, `/v1/sales/gas`, historial mock) y **no** integra hardware
Verifone (banda + térmica).

---

## P0 — Bloquean MVP operable

| ID | Gap | Estado | Evidencia / notas |
|----|-----|--------|-------------------|
| G-P0-01 | Mobile no usa el contrato vivo de ventas | done | Cliente: `POST /v1/transactions` (migrado desde `/v1/sales/gas`). Payload alineado: `product`, `amount` (string), `card_number`, `cvv`, `expiration_date` (opcional). Ver `mobile/lib/features/sales/data/sales_repository.dart`. |
| G-P0-02 | Auth mobile incompleto vs API | done | Login/register envían `installation_id` y manejan `must_change_password`. **2026-09-08:** `change-password` ahora envía `Authorization: Bearer <token>` en `AuthRepository.changePassword` (token desde `AuthCubit.changePassword` vía `previousUser.token`). Sin el Bearer el backend devolvía 401 y la contraseña no se actualizaba. |

| G-P0-03 | Token de venta no enlazado a sesión real | done | `SalesCubit.loadHistory()`, `sendIsoMessage()` y `fetchProducts()` reciben el token JWT desde `AuthCubit`. Ver `mobile/lib/features/sales/presentation/cubit/sales_cubit.dart`, `mobile/lib/features/sales/presentation/screens/sale_review_screen.dart`, `mobile/lib/features/sales/presentation/screens/sale_form_screen.dart`. |
| G-P0-04 | Sin listado/detalle de transacciones en API | done | `GET /v1/transactions` con paginación (limit/offset) implementado, filtrado por terminal (`installation_id`). Frontend reemplazó mock por datos reales. Ver `api/presentation/controllers/transactions_controller.py` y `mobile/lib/features/history/presentation/screens/sales_history_screen.dart`. |
| G-P0-05 | Producto/especie y campos de tarjeta desalineados | done | Mobile: `ProductSelector` con catálogo de `GET /v1/products`. Payload envía `product`, `card_number`, `cvv`, `expiration_date`. Ya no envía `card_holder` ni `terminal_origin`. |
| G-P0-19 | Datos de cupón y autorización para el ticket | done | **2026-11-05:** las respuestas de creación y consulta de transacciones, el listado y los ítems del cierre administrativo exponen `receipt` para ventas aprobadas, con `coupon_number` (ticket enviado en DE62) y `authorization_code` (DE38), conservando ceros iniciales. En otros estados `receipt` es `null`; identificadores históricos ausentes permanecen `null`. **2026-11-12:** mobile consume ambos campos en creación, polling e historial, los propaga hasta `OperationModel` y los imprime; se retiraron `receipt_defaults.json` y los valores mock. Validación V660P: venta aprobada `OP-261111-00000003`, cupón `00000003` y autorización `930886` impresos en original y copia. Evidencia: `mobile/lib/features/sales/{data/sales_repository.dart,domain/sale_model.dart,domain/receipt_defaults.dart}` y `mobile/test/{merchant_receipt_test,receipt_defaults_test}.dart`. Última revisión: 2026-11-12. |
| G-P0-20 | Datos del comercio de la cuenta y actualización en terminal | partial | **2026-11-05:** tabla `merchants` y asociación `users.merchant_id` con carga manual; un login exitoso y `GET /v1/me/merchant` devuelven los datos vigentes, sin comercio responden 403. La migración exige asociación en la base tras asignar comercios a cuentas existentes; el alta es manual por base de datos, se eliminó el endpoint de registro y el seed local asigna un comercio de demostración. **2026-11-06:** este repositorio conserva el legacy restaurado que valida DE42 para VeriFone; el repositorio AWS resuelve el comercio desde la terminal. El gateway envía DE42; falta verificar el comportamiento del procesador real. La API consulta el comercio de la cuenta de la venta para anulación y reverso, asumiendo que la asociación es estable. **2026-11-12:** mobile carga `MerchantStore` en memoria desde el login y ventas/comprobantes leen ese valor sin bloquearse en un request. `AuthCubit` programa `GET /v1/me/merchant` cada 15 minutos; los fallos transitorios se reintentan hasta tres veces (1 s y 2 s), conservan el último comercio y solo generan un log antes de esperar la ventana siguiente. Logout, reset y cambio de sesión limpian el store y cancelan la tarea programada. La impresión física en V660P mostró nombre, domicilio, localidad, CUIT y código reales. Pendiente: retirar de mobile el registro público ya eliminado en API, asociación cuenta-terminal en la API y revisar configuraciones en producción. Si falta un comercio válido, la anulación se rechaza y el reverso pasa a revisión manual. No se guarda una instantánea histórica de los datos del comercio en la venta. **2026-11-12:** el access token incluye `exp` a 90 días. Mobile persiste usuario, token, cambio de contraseña pendiente y comercio en el almacenamiento seguro y los restaura al reiniciar. Si el token guardado trae `exp` y ya venció, no restaura la sesión. Un 401 borra la sesión y vuelve al login; un fallo de red conserva el último comercio. Evidencia: `api/application/auth/token_service.py`, `mobile/lib/features/auth/data/session_store.dart`, `mobile/lib/features/auth/data/secure_session_store.dart`, `mobile/lib/features/auth/presentation/cubit/auth_cubit.dart`, `mobile/test/session_persistence_test.dart`, `mobile/test/startup_auth_test.dart`, `mobile/lib/features/auth/data/merchant_store.dart`, `mobile/test/merchant_receipt_test.dart`, migraciones `20261105_0014` y `20261105_0015`. Última revisión: 2026-11-12. |
| G-P0-21 | Día de negocio y hora ISO desalineados con Argentina | done | **2026-11-09:** la API dejó de derivar el contador diario desde la fecha UTC y usa `BUSINESS_TIMEZONE` (por defecto `America/Argentina/Buenos_Aires`); el gateway convierte DE12/DE13 mediante `ISO_TIMEZONE` con el mismo default. El Docker local aplica `AUTH_TIMEZONE=America/Argentina/Buenos_Aires` tanto a `authkig` como a MySQL. Los timestamps persistidos, JWT y coordinación durable permanecen en UTC. Hay pruebas de borde `00:30 UTC` → `21:30` y día anterior argentino, además de validación de zonas IANA. Pendiente operativo: confirmar que el cron externo del cierre forzado de producción exporta la misma zona. Evidencia: `api/config/settings.py`, `api/application/payments/create_transaction.py`, `payment-gateway/{config/settings.py,infrastructure/iso/message_builder.py}` y `payment_processor/docker-compose.yml`. Última revisión: 2026-11-09. |
| G-P0-22 | Gateway seleccionaba el autorizador mock ante transporte ausente o desconocido | done | **2026-11-12:** `ISO_TRANSPORT` debe elegirse explícitamente al arrancar y solo acepta `mock` o `tcp`; el mock queda restringido a `APP_ENV=local`. El lifespan valida la configuración antes de servir tráfico y `get_iso_processor` ya no convierte valores desconocidos en `MockIsoProcessor`. La prueba de regresión entra al lifespan real sin archivo `.env` y confirma que el arranque se rechaza. `make check` OK: 126 tests y cobertura 99,10%. Evidencia: `payment-gateway/config/settings.py`, `payment-gateway/main.py`, `payment-gateway/presentation/dependencies.py` y `payment-gateway/tests/test_transport_guard.py`. Última revisión: 2026-11-12. |
| G-P0-23 | Secretos de laboratorio si falta el ambiente | done | **2026-11-12:** `get_settings()` exige `APP_ENV` explícito. **2026-12-05:** solo admite `local` y `production`; los demás valores impiden el arranque. Fuera de `local` rechaza el JWT de laboratorio, un secreto de menos de 32 caracteres y una `DATABASE_URL` cuyo usuario y contraseña parseados son `solidaridad` / `solidaridad`. `Settings()` conserva los defaults de laboratorio. Compose no tiene default de `POSTGRES_PASSWORD`. Los gates E2E y `recovery-concurrency-local` exportan `APP_ENV=local`. Evidencia: `api/config/settings.py`, `api/tests/test_lab_secrets.py`, `api/docker-compose.yml`, `api/Makefile` y `Makefile`. Última revisión: 2026-12-05. |
| G-P0-06 | Lectura de banda (Verifone) | done | **Rama 1 (2026-11-08):** bridge PSDK portado del POC al mobile. `PsdkBridge.kt` + `MainActivity.kt` (canales `com.solidaridad.poc_verifone/psdk` y `psdk_events`) en `mobile/android/app/src/main/kotlin/`. Dart facade `PsdkBridge` + mock `PsdkMsrMock` en `mobile/lib/psdk/`. `.aar` PaymentSDK-4.1.0-sdi en `mobile/android/app/libs/`. `build.gradle.kts` con `minSdk=24` y dependencia `.aar`. `AndroidManifest.xml` con permisos Verifone. Build debug OK. **Rama 2 (2026-11-08):** `WaitingForCardScreen` como `StatefulWidget` conectado al PSDK (`initialize()` + `readMsr(timeoutSec: 30)`), mapea PAN/vencimiento a `showReview`. **Rama 3 (2026-11-08):** gateway DE22 dinámico (`entry_mode` "012"/"022", DE35 track2 para banda) + API `entry_mode`/`track2` en `CreateTransactionRequest`. `make check` OK en gateway y API. **Rama 4 (2026-11-08):** mobile `registerSale` envía `entry_mode` ("022" banda / "012" manual) y `track2` (si está disponible) en el payload. `flutter analyze` OK. **Rama 5 (2026-11-08):** fix de CVV para banda — la banda no contiene CVV, pero la API rechazaba `cvv: ''` (schema `min_length=3` → 422 y `_validate_cvv` → 400), por lo que la venta por banda fallaba antes de persistir (no aparecía en historial) aunque la tarjeta tuviera saldo. `cvv` ahora es opcional en `CreateTransactionRequest` y la validación se omite para `entry_mode='022'`. Tests en `test_create_transaction.py` y `test_transactions_http.py`; `make check` OK (118 tests, cobertura 95%). **2026-10-09 (refactor):** el ciclo del lector se extrajo a `mobile/lib/psdk/psdk_card_reader.dart` (`PsdkCardReader`: `ensureReady` + `readCard` + `cancel`), compartido por venta, consulta de saldo y `ReceiptPrinter`; `MsrCardData` se movió a `mobile/lib/psdk/msr_card_data.dart`. Nuevo `mobile/test/psdk_card_reader_test.dart` (9 casos). `flutter analyze` OK, `flutter test` OK (24 tests). **2026-09-28 (VE-12):** `readCard` espera `cancelReadMsr` → `tearDown` antes de devolver éxito o fallo, y `cancel()` no vuelve a apagar el SDK si esa sesión ya se liberó. El `dispose` de `WaitingForCardScreen` y `BalanceWaitingForCardScreen` usa `unawaited(cancel())` solo para abortar una lectura en curso. **2026-09-30 (VE-15):** `MsrCardData` toma los primeros 4 dígitos posteriores al `=` aunque el service code venga pegado (`=YYMMSSS?`); el formato corto `=YYMM?` y un `tags.expiry` ya presente se conservan. Si no hay `=`, los 4 dígitos que siguen al PAN son el vencimiento (`PANYYMM…` → `YYMM`); si no alcanzan, queda vacío. `PsdkBridge` loguea largo en bytes y si la pista BCD trae nibble `D`, sin PAN ni track. Si el `=` no deja 4 dígitos, esos 4 son los que siguen al PAN. `PsdkBridge` también loguea `separatorIndex`. Pase en V660P (2026-09-30): `length=12 separatorD=true` y `tags.expiry` vacío. Tests en `mobile/test/msr_card_data_test.dart`. **2026-11-06:** la lectura deja la sesión abierta para la impresora. `cancel()` aborta la pasada en curso y no apaga una sesión sana. El arranque se reintenta hasta tres veces, y un `success` sin `sdiReady` no habilita `readMsr`. |




| G-P0-07 | Impresión de ticket en térmica (Verifone) | partial | **2026-08-14:** impresión automática al aprobar la venta + reimpresión desde el detalle del historial. `ReceiptFormatter` (HTML térmico) en `mobile/lib/features/sales/domain/receipt_formatter.dart`; facade `ReceiptPrinter` (inicializa PSDK y llama a `PsdkBridge.printHtml`) en `mobile/lib/features/sales/data/receipt_printer.dart`; disparo automático en `sale_status_screen.dart` (con estado imprimiendo/impreso/error + REIMPRIMIR) y botón IMPRIMIR TICKET en `sale_detail_screen.dart`. **2026-08-15:** fix de crash en `SaleStatusScreen` — `ModalRoute.of(context)` se llamaba en `initState()` (prohibido: usa `dependOnInheritedWidgetOfExactType`); se movió la lectura de argumentos y el disparo de impresión a `didChangeDependencies()` con flag `_initialized`. `flutter analyze` OK. **2026-09-28 (VE-12):** el lector suelta el PSDK al terminar la lectura, antes de que `ReceiptPrinter` vuelva a inicializar para el ticket. **2026-11-06:** la impresora reutiliza la sesión del lector. El arranque se reintenta hasta tres veces y un `printHTML` ya ejecutado no se reenvía. Una venta aprobada imprime original y copia. **2026-11-12:** validación física V660P de `OP-261111-00000003`: salieron original y copia con comercio, cupón y autorización reales, sin el perfil mock ni la línea de lote. TC-V-013 queda cubierto por esta pasada; sigue pendiente TC-V-018 (tres ventas seguidas). **2026-11-18:** una consulta de saldo aprobada imprime automáticamente una sola copia cliente y permite reintentar un fallo conservando la fecha. El ticket toma nombre, domicilio, CUIT y código desde el comercio vigente de `AuthCubit`, usa `ACTUAL` como lote administrativo y no restaura `receipt_defaults.json`; sin comercio muestra error y no invoca la térmica. Evidencia: `mobile/lib/features/balance/presentation/screens/balance_status_screen.dart`, `mobile/lib/features/sales/{data/receipt_printer.dart,domain/receipt_defaults.dart,domain/receipt_formatter.dart}` y `mobile/test/{balance_receipt_test.dart,balance_status_screen_test.dart,receipt_printer_test.dart}`. Pendiente: validación física de consulta de saldo y de su reimpresión en V660P. Última revisión: 2026-11-18. |
| G-P0-08 | `installation_id` desde config de terminal | partial | **2026-12-04:** Android consulta `terminal_settings.terminal_id` de VHQ al arrancar, cada 15 minutos y al volver al primer plano. El store conserva el último ID válido en almacenamiento seguro ante lecturas fallidas, vacías o inválidas. Si cambia el ID, espera a que el operador salga del flujo en curso, borra la sesión local y vuelve al login. `INSTALLATION_ID` queda como alternativa explícita y el demo `05000001` solo se aplica automáticamente en debug/profile. Evidencia: `mobile/lib/core/config/{terminal_config,terminal_store}.dart`, `MainActivity.kt`, `auth_cubit.dart`, 222 pruebas de Flutter y APK debug `android-arm`. Pendiente: cambiar el parámetro desde VHQ con la app abierta en un V660P y verificar la sincronización del agente, el nuevo login, DE41 y el comprobante. El build release se sigue en G-P0-24. Última revisión: 2026-12-04. |
| G-P0-24 | R8 bloquea el APK release por clases faltantes del PaymentSDK | open | **2026-12-04:** `flutter build apk --release --target-platform android-arm --dart-define=API_BASE_URL=https://api.example/v1` falla en `:app:minifyReleaseWithR8`. R8 reporta clases de ZXing, USB Serial, Kotlin reflection y `com.verifone.sdi.payment_sdk.BR`. Se reprodujo la misma lista en `c76f659`, anterior a la integración de VHQ. El APK debug sí compila. **2026-12-05:** se reprodujo el mismo bloqueo al validar H6 con `USE_MSR_MOCK=true`. Última revisión: 2026-12-05. |
| G-P0-09 | Android bloquea conexiones HTTP / red a backend local | done | `INTERNET` permanece en el manifest principal. **2026-11-12:** cleartext se habilita solo en los overlays debug/profile para el backend de laboratorio; release usa `networkSecurityConfig` con `cleartextTrafficPermitted="false"`. **2026-12-05 (O10):** la API no habilita CORS por defecto; `CORS_ORIGINS` admite orígenes HTTP(S) explícitos y rechaza comodines, entradas vacías y rutas. Solo los orígenes configurados reciben autorización con credenciales. `/docs`, `/redoc` y `/openapi.json` se publican solo en `local`. Evidencia: `api/config/settings.py`, `api/main.py` y `api/tests/test_cors.py`. Última revisión: 2026-12-05. |
| G-P0-10 | ApiConfig usaba IP fija `10.0.2.2` incompatible con web y dispositivos reales | done | `SalesRepository` usa `ApiConfig.baseUrl` igual que los demás repositorios. **2026-11-12:** `10.0.2.2` queda exclusivamente como default de laboratorio Android en debug/profile. Release no tiene fallback y bloquea el arranque si no recibe una URL HTTPS válida por `--dart-define`. Última revisión: 2026-11-12. |
| G-P0-11 | Política de contraseñas débil (solo valida longitud, no complejidad) | open | TC-010: contraseña `"12345678"` (solo números) fue aceptada en registro. La política solo valida mínimo 8 caracteres. No requiere mayúsculas, minúsculas, números ni símbolos. Ver hallazgo #8 en `docs/test_cases_index.md`. |
| G-P0-16 | `must_change_password` no se forzaba en registros nuevos | done | **Histórico:** el endpoint de registro fue eliminado el 2026-11-05; el alta manual debe establecer `must_change_password`. **Fix anterior (2026-08-03):** `register_user.py` seteaba `must_change_password=False` siempre, impidiendo forzar el cambio de contraseña en el primer login. Se corrigió a `True` en `api/application/auth/register_user.py` línea 62. Tests actualizados en `test_register_user.py` y `test_auth_register_http.py`. Ver hallazgo #6 en `docs/test_cases_index.md`. |
| G-P0-12 | Endpoint de detalle de transacción no implementado | done | **2026-10-14 (RA-08):** `GET /v1/transactions/{transaction_number}` quedó aislado a la terminal autenticada y proyecta el estado público de recuperación (`PENDING / PROCESSING` o `PENDING / UNDER_REVIEW`) sin exponer jobs ni datos sensibles. Pruebas de contrato, aislamiento y OpenAPI en `api/tests/test_get_transaction_status.py`. Última revisión: 2026-10-22. |
| G-P0-13 | Tests automatizados del gateway fallan por código 96 | done | **Fix aplicado (2026-08-04):** los tests `test_authorize_http_approved_mock` y `test_authorize_http_declined_mock` ahora fuerzan el `MockIsoProcessor` vía `dependency_overrides` en `payment-gateway/tests/test_authorize_http.py`, haciéndolos deterministas independientemente del `.env` local (`ISO_TRANSPORT=tcp`). `make check` pasa: lint ✓, typecheck ✓, 34 tests ✓, cobertura 98.75% ✓. Ver hallazgo #20 en `docs/test_cases_index.md`. |
| G-P0-14 | Procesador no setea DE39 (código de respuesta) en varios escenarios | open | El procesador C solo setea `respcode_39` en algunos casos (ej: código 05 para TRANS_DENY). En otros escenarios (monto $100, terminal inválida, tarjeta sin saldo, tarjeta vencida) el DE39 queda vacío. El gateway interpreta DE39 vacío como código 96 (`response_mapper.py` línea 22: `code = (iso.respcode_39 or "").strip() or "96"`). Esto causa que el gateway devuelva `FAILED` en lugar de `DECLINED` con el código correcto. Requiere fix en `auth_thread.c` para asegurar que DE39 siempre tenga un código de respuesta válido. |
| G-P0-15 | Flujo completo app → API → gateway → procesador funciona en dispositivo real | partial | **2026-10-05:** se retiró la adaptación del procesador por la discrepancia entre el PAN del tag Verifone y el Track 2. La app usa el PAN/vencimiento leídos para completar el contrato existente; API/gateway emiten el layout manual histórico (`DE22=0012`, DE2/DE14, sin DE35), de modo que `authkig` no cambia. **2026-12-03:** `payment_processor/legacy/bin/compile.sh desa` prepara una compilación nativa y configuración de ejecución para la DB de desarrollo `192.168.100.16`, indicada por el responsable, sin iniciar el servicio ni cargar datos; conserva los datos del `authkig.conf` común e ignorado por Git, modificando solo el host. `payment_processor/DEPLOY_ON_PREMISES.md` documenta acceso y despliegue manual preservando scripts, rutas y supervisión existentes; falta identificar la programación real del cierre antes de instalar. Se asume que usuario, contraseña y nombre de base son comunes a los ambientes; resta verificarlo. **2026-12-04:** desplegado el commit `ceb638a` en `192.168.0.16`, con daemon histórico `AUTHKIG_DAEMON`, autorizador `AUTHKIG` y puerto `4452` activos; conectividad TCP a `192.168.100.16:3306` comprobada desde el servidor. Se instalaron los binarios de cierre y acumulador sin ejecutarlos. Pendiente: confirmar autenticación y operación con la base, identificar el cron real del cierre, preparar datos de prueba y verificar una venta y una consulta de saldo en V660P. Última revisión: 2026-12-04. |

| G-P0-17 | App mobile no maneja tokens expirados (401) | done | **Fix aplicado (2026-08-05):** `SalesRepository` y `AuthRepository` detectan 401 y propagan `SessionExpiredException` / `sessionExpired=true`. Los cubits emiten `SalesSessionExpired` / `AuthSessionExpired` y las pantallas (`SaleProcessingScreen`, `SalesHistoryScreen`, `SaleFormScreen`, `ChangePasswordScreen`) hacen logout y redirigen a login limpiando la pila. Ver hallazgo #22 y TC-060 en `docs/test_cases_index.md`. |

| G-P0-18 | Transacción de demo siempre rechazada por comercio inválido en autorizador | done | **Fix (2026-08-08):** `utils/demo/03_fix_demo.sql` montado por compose como paso `03` del init de MySQL: terminal `05000001` → `cod_comercio='012502'`, saldo en tarjetas de demo, `venta_min_horas_ultima_venta=0`. Recarga posterior sin reset: `make -C payment_processor recarga` (`utils/demo/recarga.sql`). Ambos auxiliares quedan fuera de `docker/mysql`. Guía: `docs/demo-transaccion-aprobada.md`. **2026-11-08:** el saldo en `sgas_usuario_cta` es por producto; ahora `03_fix_demo.sql` y `recarga.sql` cargan saldo para los 5 productos (993–997) en `6063007014007403` y `6063007014007401`, para que cualquier garrafa se apruebe (antes solo la de 10 kg, código 06). |



---

## P1 — Fase 0 / robustez incompleta

| ID | Gap | Estado | Evidencia / notas |
|----|-----|--------|-------------------|
| G-P1-01 | Usuario habilitado / altas solo desde central | done | Decisión de producto: los usuarios son dados de alta únicamente por la empresa (vía Postman/central). El formulario de registro de la app mobile no se usará en producción. **2026-11-05:** se eliminó `POST /v1/auth/register`; las cuentas se dan de alta directamente en la base con comercio obligatorio. Ver comentarios en TC-007 a TC-013 y TC-057/TC-058 en `docs/test_cases_index.md`. |
| G-P1-02 | Reintentos e idempotencia en mobile | done | API usa `Idempotency-Key` y estados `PENDING`/`UNKNOWN`. **2026-11-09:** manual y banda llaman `prepareSale` / `prepareSaleFromMsr`, generan una única clave y envían directo a procesamiento; la pantalla/ruta de confirmación fue eliminada. El formulario manual se bloquea antes de preparar la venta para que dos toques no generen otra clave ni otro `POST`. El botón `REINTENTAR` de un error de red conserva la misma clave y `sendIsoMessage` ignora un segundo envío durante `SalesProcessing`/`SalesAwaitingAuthorization`. `202 PENDING` se consulta por número de operación, sin reenviar el `POST`. **2026-11-10:** mientras la pantalla procesa no permite salida manual, logout ni back de Android. Al vencer los 30 segundos, conserva la pendiente en historial y permite una venta independiente con otra clave; esto no habilita el cierre del lote. Evidencia: `mobile/test/{sale_direct_charge_test,sales_polling_test,terminal_layout_test}.dart`. Última revisión: 2026-11-10. |

| G-P1-03 | Logs de auditoría en gateway (sin datos sensibles) | partial | **2026-11-13:** el transporte ISO registra etapa (`connect`, `tls`, `send`, `read_header`, `read_body`), MTI, clase y errno del error y código de motivo TLS filtrado; no registra mensajes de excepción arbitrarios, PAN, ISO ni certificados. Las respuestas ISO inválidas se identifican sin datos del payload. Se mantienen los contratos de error y no se agrega reintento. `make check` OK: 142 tests y cobertura 97,77 %. Pendiente: capa de auditoría y correlación de request/response y validación de los logs en el despliegue. Evidencia: `payment-gateway/infrastructure/iso/tcp_processor.py` y `payment-gateway/tests/test_transport_logging.py`. Última revisión: 2026-11-13. |
| G-P1-07 | Fallback silencioso en errores de red de mobile | done | **2026-09-28 (VE-14):** `fetchProducts()` y `fetchHistory()` lanzan `DataLoadException` ante timeout, red o HTTP distinto de 200. El formulario (`sale_form_screen.dart`) y el historial (`sales_history_screen.dart`) muestran aviso con **REINTENTAR**. Una página siguiente fallida no borra las ventas ya cargadas. Un historial 200 vacío sigue diciendo «No hay transacciones registradas.». Los textos de cantidad usan `unit.plural` del catálogo. Ver hallazgo #23 en `docs/test_cases_index.md`. |
| G-P1-04 | Deploy AWS + conectividad on-prem | partial | **Verificado 2026-10-25:** `Production-PaymentGatewayStack` sigue estable con una tarea `payment-gateway`, fck-nat, Elastic IP, Cloud Map y endpoints privados. `Production-ApiStack` está desplegado en la misma VPC `10.64.16.0/20`: ALB HTTPS público, ECS/Fargate API privada, RDS PostgreSQL privado con protección contra borrado, secretos JWT/M2M por ARN completo, alarmas y acceso API → gateway/RDS de mínimo privilegio. Pipeline `Succeeded`, stack `CREATE_COMPLETE`, target healthy y `https://api.tarjetasolidaridad.com.ar/ping` → `{"status":"ok"}`. `/ping` es liveness sin dependencia de DB/ISO. Pendiente: altas SQL reales y una transacción ISO end-to-end autorizada. La VPC central exclusiva de conectores queda para una fase futura. |
| G-P1-04a | Enrutamiento ISO por ambiente | partial | **2026-11-12:** el gateway exige `ISO_ENVIRONMENT` (`dev`, `qa`, `prod`) y selecciona internamente TPDU/DE24: `6000080000`/`0008`, `6000090000`/`0009` y `6000040000`/`0004`. CDK define `prod` para el gateway; se prevé validar con tarjetas de prueba coordinadas con el procesador. Los NII fueron informados por el dueño del procesador; la composición de TPDU y DE24 para desarrollo y homologación se infiere del ejemplo legacy y requiere confirmación y prueba end-to-end antes de operar. **2026-11-13:** la definición ECS desplegada usa `prod`; una consulta de saldo devolvió errores 502 y un diagnóstico independiente confirmó TCP conectado y rechazo durante TLS (`SSLV3_ALERT_HANDSHAKE_FAILURE`). **2026-11-14:** el responsable indicó `10.64.16.197:4452` sin TLS y con los mismos NII. CDK configura TCP privado, restringe la salida del gateway a esa IP/puerto y agrega entrada en el SG del destino solo desde el SG del gateway; deja de inyectar credenciales TLS. Pendiente desplegar y validar conectividad y saldo ISO end-to-end. Evidencia: `payment-gateway/config/settings.py`, `payment-gateway/tests/test_iso_environment.py`, `cdk/lib/stacks/payment-gateway-stack.ts` del repositorio `solidaridad`. Última revisión: 2026-11-14. |
| G-P1-05 | Base URL / ambientes en mobile | done | `ApiConfig` usa `--dart-define=API_BASE_URL=...`. **2026-11-12:** debug/profile conservan los defaults locales; release exige HTTPS, autoridad y host, rechaza credenciales/query/fragmento, normaliza barras finales y muestra un error de configuración antes de crear repositorios cuando el valor falta o es inválido. Tests unitarios, de startup y de manifests en `mobile/test/api_config_*.dart`. Última revisión: 2026-11-12. |
| G-P1-06 | Captura de tarjeta y layout ISO | done | **2026-10-05:** se descartó el diseño de `entry_mode`/Track 2 dinámicos porque adaptaba el C legacy al cliente. La banda y el ingreso manual comparten el contrato API de PAN + vencimiento `YYMM`; el CVV queda opcional por compatibilidad y no se reenvía. El gateway siempre arma el formato histórico (`DE22=0012`, DE2/DE14, sin DE35) y el procesador queda sin adaptaciones de captura. |


| G-P1-08 | UI mobile de anulación | partial | Flujo para resultado definitivo: botón "ANULAR VENTA" en el detalle, reingreso de tarjeta y `VoidResultScreen`. **2026-10-22 (VA-01):** ante `200/FAILED` con `reason=UNDER_REVIEW`, mobile muestra “Anulación en verificación”, no vuelve a enviarla y conserva la venta como aprobada en historial. Falta validación en V660P e impresión específica del handoff; ver G-P1-17. |
| G-P1-09 | Reverso automático (MTI `0400`) ante `UNKNOWN`/timeout | partial | **RA-00 (2026-10-12):** contrato caracterizado con fixtures binarias y ejecución contra `authkig` + MySQL locales. **Decisión 2026-10-13:** el `0400` solo se genera para un `0200` previamente enviado y `0410/00` se acepta como confirmación; un `0400` sin original no interviene en el cálculo de saldo, reportes ni cierre. **RA-01:** se agregaron `ReverseCommand`, `ReversalResult`, `IsoProcessor.reverse`, mock, transporte TCP de un solo intento y `build_reversal_request` separado de la anulación. **RA-02:** `POST /v1/reverse` ejecuta un intento y distingue `NOT_SENT` de `INDETERMINATE`. **RA-03 (2026-10-13):** `transactions` persiste datos y outcome de recuperación antes del efecto externo; filas históricas quedan fuera de recuperación automática. **RA-04 (2026-10-13):** migración `20261013_0009`, modelos y repositorios agregan `processor_jobs` y `payment_processing_config`, fila `default`, constraints y validación de transiciones, sin ejecutar aún un worker. **RA-05 (2026-10-13):** la API tipa autorización como `APPROVED`/`DECLINED`/`NOT_SENT`/`INDETERMINATE`, incorpora el puerto y cliente HTTP de `/v1/reverse`, clasifica fallos de transporte/HTTP y conserva contratos separados para balance y anulación. **RA-06 (2026-10-14):** la API toma un snapshot de política, reintenta el mismo `0200` solo tras `NOT_SENT`, conserva STAN, ticket e `Idempotency-Key`, aplica backoff/jitter dentro del presupuesto síncrono y publica `FAILED` únicamente al agotar resultados no enviados. Cada intento queda registrado sin PAN, vencimiento ni clave de idempotencia. **RA-07 (2026-10-14):** un resultado `INDETERMINATE` mantiene la venta en `PENDING` y, antes de responder `202`, persiste atómicamente el resultado, un único job `REVERSE/READY` con STAN de reverso y evento de auditoría. No se llama a `reverse()` durante el request. Un watchdog explícito bloquea pendientes envejecidas sin job y las encola conservadoramente. **RA-08 (2026-10-14):** `GET /v1/transactions/{transaction_number}` queda aislado a la terminal autenticada y proyecta `READY`/`PROCESSING`/`RETRY` como `PENDING / PROCESSING` (polling de 2 s, sin nueva venta) y `MANUAL_REVIEW` como `PENDING / UNDER_REVIEW` (sin polling, nueva venta permitida), sin exponer detalles del job. El `POST` y su replay devuelven la misma proyección; `VOIDED` conserva su contrato de anulación independiente. Evidencia: pruebas de contratos públicos, aislamiento y OpenAPI. **RA-09 (2026-10-14):** `ReversalJobWorker.run_once()` reclama a lo sumo un `REVERSE` vencido con `FOR UPDATE SKIP LOCKED`, confirma el claim antes de red y lo protege con `claim_token`; reconstruye el `0400` desde Postgres, reintenta solo `NOT_SENT` con backoff, confirma `FAILED` tras `REVERSED_CONFIRMED` y pasa rechazo, agotamiento, ambigüedad o datos faltantes a `MANUAL_REVIEW`. **RA-10 (2026-10-14):** el monitor mueve un `PROCESSING` vencido a `MANUAL_REVIEW` y abre una alerta durable única. **RA-11 (2026-10-14):** cada proceso FastAPI puede activar un thread de recuperación con sesión y cliente por vuelta; lifecycle, shutdown con gracia, monitoreo de jobs abandonados y readiness observable quedan cubiertos. En esa etapa la activación quedaba deshabilitada por defecto; desde 2026-11-10 está habilitada. **RA-12 (2026-10-14):** casa central consulta temporalmente por SQL de solo lectura, sin rol ni endpoints de API; la resolución auditada y el reintento manual quedan diferidos. **2026-11-10:** la migración `20261110_0016` separa `reversal_grace_seconds` (45 s por defecto), persiste `authorization_last_attempt_at` al iniciar cada intento, agenda los jobs ambiguos desde ese instante y hace que el watchdog mida desde el intento en lugar de `created_at`. No se reenvía un `0200` ambiguo. El timeout mitiga, pero no elimina, la carrera del legacy. RA-13 ya está aplicado; queda pendiente la herramienta administrativa de resolución y validar el despliegue del worker. Última revisión: 2026-11-10. |
| G-P1-17 | Anulación ambigua sin recuperación durable | partial | **2026-10-22 (VA-00/VA-01):** la sonda contra `authkig` probó que el `0400/020000` recibe `0410/00` pero deja activa la fila de anulación: `anula_cupon()` guarda vencimiento `NULL` y `reversa_cupon()` exige DE14 para hallarla. La migración `20261022_0013` agrega `void_operations` y alertas únicas; la API persiste la intención antes del gateway, mantiene la venta `APPROVED`, clasifica `NOT_SENT`/`INDETERMINATE`, expone `POST`/`GET .../void` y proyecta lo ambiguo como `FAILED` con `reason=UNDER_REVIEW` (estado interno `UNDER_REVIEW`) sin job emisor de `0400`. `202` queda reservado para estado público `PENDING`; las anulaciones terminales devuelven `200`. El cierre de lote y solo una nueva anulación del mismo cupón quedan bloqueados; las demás ventas permanecen independientes. Mobile presenta el handoff. Pendiente: aplicar la migración en los ambientes, herramienta administrativa auditada para resolver revisiones y validación V660P. Evidencia: `docs/diseno-recuperacion-anulaciones.md`, `api/tests/test_void_transaction.py` y contrato legacy. |
| G-P1-15 | PAN de recuperación persistido en texto plano amplía deuda PCI | open | **RA-03 (2026-10-13):** aceptación de riesgo ya definida en `plan-reversos-automaticos.md`. El PAN y vencimiento se guardan para recuperación durable, pero se excluyen de respuestas, eventos, errores y `repr`; CVV nunca se persiste. Pendiente: cifrado/tokenización a nivel aplicación, política de retención/borrado, controles y auditoría de acceso a DB/backups. |
| G-P1-16 | Métricas y alertas automáticas de recuperación | open | **RA-16 (2026-10-15):** se difiere la exposición de métricas por estado, antigüedad, intentos y tiempo de resolución. Mientras tanto, operación usa `GET /health/ready`, alertas durables `recovery_alerts` y eventos estructurados sin datos sensibles; ver `docs/runbook-recuperacion-pagos.md`. |
| G-P1-11 | Resultado de venta con texto y código fijos | done | **2026-09-24 (VE-05):** el rechazo, el fallo técnico y el error de conexión muestran `userMessage` en el subtítulo. La fila de un rechazo usa ese texto, o «Rechazada» si no hay mensaje; ya no pinta `51 (Fondos insuficientes)`. **2026-10-15:** un `status: UNKNOWN` queda en `PaymentResult.failed` y un `PENDING` sigue en curso. El timeout del cliente permanece como error de conexión para reintentar con la misma clave. **2026-10-22:** `response_messages.py` adopta las descripciones del catálogo del cliente para los DE39 listados (`00` → «Aprobada»); los no incluidos conservan «Pago rechazado», y una anulación aprobada mantiene «Anulación aprobada». **2026-11-07 (QA-005):** la API publica `response_code` en creación, detalle, listado y cierre de lote; mobile lo conserva en la operación y el comprobante de un rechazo muestra «Denegada (DE39)», su motivo y no agrega firma. La venta aprobada conserva original para comercio y copia para cliente. **2026-11-12:** cupón y autorización dejaron de ser mock y se toman de `receipt`; ver G-P0-19. Evidencia: `api/tests/test_transactions_http.py`, `mobile/test/{sales_repository_register_test,receipt_formatter_test,merchant_receipt_test}.dart`. Última revisión: 2026-11-12. |
| G-P1-12 | Errores 400/409 de la API no llegan al operador | done | **2026-09-24 (VE-06):** `apiUserMessage` lee `user_message` y, si no viene, `message`, en la venta y en la anulación. Si el servidor no manda texto, se mantiene el fallback genérico. Test: `mobile/test/sales_repository_messages_test.dart`. |
| G-P1-10 | Historial de estados de transacción (audit trail) | partial | Tabla `transaction_status_events` + escritura en `TransactionRepository` (`CREATED`, `AUTHORIZATION_ATTEMPT`, `GATEWAY_RESULT`, `REVERSAL_ENQUEUED`, `VOID_RESULT`, `IDEMPOTENT_HIT`). Migraciones `20260807_0006` y `20261014_0010`; esta última agrega número y outcome de cada intento de autorización sin PAN, vencimiento ni `Idempotency-Key`. **RA-07 (2026-10-14):** el resultado ambiguo y el enqueue del job de reverso quedan auditados antes de responder. **Pendiente:** exposición API/detalle (cuando se priorice; no en esta etapa). Distinto de G-P1-03 (audit ISO del gateway). Última revisión: 2026-10-14. |
| G-P1-13 | Pantalla de resultado desbordada en el V660P ("Bottom overflowed by 79 pixels") | done | **2026-08-24:** la pantalla de venta aprobada mostraba el error de debug "Bottom overflowed by 79 pixels" (contenido que no cabía en la altura y se cortaba por abajo). Se corrigió compactando el layout sin scroll (no apto para POS touch): header 180→120px, se eliminó el `Transform.translate(0,-20)`, ícono 100→64, espaciados/paddings reducidos y `maxLines`+elipsis en títulos. Aplicado a `SaleStatusScreen` y `VoidResultScreen`. `flutter analyze` OK y tests OK. Ver "Último cambio" 2026-08-24 (UI). |
| G-P1-14 | Consulta de saldo parcial presentada como completa | done | **2026-10-06:** antes la API llamaba los cinco productos en serie y devolvía `APPROVED` con las filas que alcanzaban a responder. Ahora las despacha concurrentemente, espera los resultados terminales del gateway/cliente ISO y devuelve `FAILED` sin saldos si cualquiera tuvo un fallo técnico terminal (`FAILED`, `UNKNOWN` o excepción). El código `06` no es fallo técnico: conserva la fila en `0.00`. Tests en `api/tests/test_check_balance.py`. |

### Actualización G-P1-09 — 2026-10-14

**RA-13:** el cierre normal bloquea, en la misma transacción y con las
transacciones actuales bloqueadas, cualquier lote con una transacción `PENDING`,
outcome `INDETERMINATE` o job de reverso `READY`, `PROCESSING`, `RETRY` o
`MANUAL_REVIEW`. El conflicto no expone datos sensibles e indica esperar la
finalización o solicitar la futura resolución administrativa. La inserción del
job queda serializada por el lock de la transacción; las ventas creadas después
del snapshot no son parte del cierre y permanecen en el lote siguiente.

**Evidencia:** `api/tests/test_transaction_repository.py` verifica el orden de
lock y consulta, los cuatro estados de job bloqueantes, `PENDING` e
`INDETERMINATE`, y que una operación confirmada sin job abierto puede cerrar.
La nota anterior que marcaba RA-13 como pendiente queda reemplazada por esta
actualización. Pendiente: operación/resolución auditada por casa central.

**RA-14:** la terminal consulta la proyección pública aislada por terminal de
una autorización `PENDING` por su `transaction_number`. Conserva esa referencia
y su idempotencia inicial, respeta `poll_after_seconds`, no envía un nuevo
`0200` durante polling ni ante fallos transitorios, y puede reanudar desde el
historial tras reinicio. `UNDER_REVIEW` detiene la consulta automática.

**Actualización RA-14 — 2026-11-10:** la prohibición de un segundo `0200`
aplica al mismo intento de venta, que conserva su `Idempotency-Key`; no impide
una venta independiente. La pantalla de procesamiento no admite salida manual.
Al vencer los 30 segundos, muestra la operación como pendiente, indica que no
debe repetirse y permite consultarla en el historial antes de liberar una nueva
venta. El cierre sigue usando el estado durable y rechaza el lote mientras
exista una operación que pueda cambiar. `may_start_new_sale` se conserva por
compatibilidad de contrato, pero Mobile ya no lo usa para bloquear el
formulario.

**RA-15:** `UNDER_REVIEW` se representa como una verificación, no un rechazo.
La terminal entrega e imprime un comprobante con la referencia y el PAN siempre
enmascarado, alerta sobre el posible cobro duplicado, conserva la operación en
historial para consulta manual y habilita una nueva venta con otra
`Idempotency-Key`.

**RA-16 (actualizado 2026-10-15):** Readiness se degrada si el loop queda stale; los eventos incluyen
`transaction_number`, job, estado y código sanitizado. Las pruebas impiden que
un PAN sintético completo alcance logs, eventos, persistencia operacional o
respuestas. El procedimiento de alerta durable, revisión manual y lote
bloqueado está en `docs/runbook-recuperacion-pagos.md`. Pendiente: métricas y
alertas automáticas de recuperación, más resolución administrativa auditada por
casa central.

**RA-17 (2026-10-15):** la matriz integral determinista cubre aprobación,
rechazo, agotamiento `NOT_SENT`, autorización ambigua, reverso confirmado,
reintento de reverso, respuesta ambigua, crash/timeout con alerta y dos workers
compitiendo por el mismo job. El procedimiento de
`docs/rollout-recuperacion-reversos.md` fija los valores iniciales, la
activación canary, el rollback que sólo detiene nuevos claims y la conciliación
sin PAN. El gap sigue `partial`: falta ejecutar la activación controlada en los
ambientes reales y una resolución administrativa autenticada/auditada para
`MANUAL_REVIEW`.

**Actualización RA-17 — 2026-11-10:** el worker está habilitado por defecto;
`false` queda como override de mantenimiento, rollback o pruebas. La matriz
PostgreSQL real se ejecuta con `make -C api recovery-concurrency-local` y cubre
locks entre dos watchdogs, enqueue contra aprobación tardía/cancelación y la
precedencia de un reverso confirmado. Los cuatro relojes de autorización y
recuperación quedaron separados por la migración `20261110_0018`. Esta nota
reemplaza las referencias anteriores a desactivación por defecto y al campo
compartido `processing_timeout_seconds`.

### Actualización G-P1-15 — 2026-10-14

**RA-16:** continúa abierta la deuda PCI por PAN y vencimiento en texto plano,
pero ahora existen un detector de fugas con PAN sintético y un procedimiento
para que operación consulte sólo campos no sensibles. El runbook exige mínimo
privilegio, revisión de grants, cifrado/custodia de backups, prohibición de
dumps no autorizados y datos sintéticos fuera de producción. Pendiente aplicar
los controles en infraestructura, tokenizar/cifrar a nivel aplicación,
retención/borrado y auditoría efectiva de accesos.

---

## P2 — Post-MVP / mejoras

| ID | Gap | Estado | Evidencia / notas |
|----|-----|--------|-------------------|
| G-P2-01 | UX: manual solo como fallback | done | **2026-11-09:** **Tarjeta** usa la lectura de banda real de `WaitingForCardScreen` y **Ingreso manual** permanece como fallback. Ambos medios validan/preparan la captura, envían el cobro y abren **Procesando Transacción** sin confirmación intermedia. QR sigue fuera del MVP y muestra “disponible pronto” (G-P2-03); cuando se implemente deberá conservar el mismo cobro directo. Evidencia: `mobile/test/sale_direct_charge_test.dart`. Última revisión: 2026-11-09. |
| G-P2-02 | Track2 en authorize cuando hay swipe | invalidated | **2026-10-05:** se decidió no transportar Track 2 fuera de la capa de captura. El procesador recibe el layout manual histórico con PAN y vencimiento; ver G-P1-06. |
| G-P2-03 | App usuario + QR | open | Módulo posterior del PDF; no iniciado. |
| G-P2-04 | Web de observabilidad | open | Módulo posterior del PDF; no iniciado. |
| G-P2-05 | OCR / NFC / iOS | open | Extras del PDF; fuera del MVP Verifone Android. |
| G-P2-06 | Branding (logo en cabecera) + barra inferior en pantallas interactivas | done | **2026-11-09 (mockup `mobile/assets/Screen 1.jpg`):** se registró `assets/logo.png` en `pubspec.yaml`. Nuevos widgets `mobile/lib/core/widgets/brand_logo_image.dart` (logo blanco) y `mobile/lib/core/widgets/app_bottom_nav_bar.dart` (barra fija: ← atrás | botón VENTA → `AppRoutes.saleForm` | ⋯ "más" que abre desplegable blanco vía `HeaderMenuButton`). El logo se incorporó a las cabeceras de las **13 screens interactivas con ícono de usuario** (misma línea que el ícono; en `AuthHeader` se parametrizó `showLogo`) y la barra inferior se conectó al `Scaffold` de todas las pantallas interactivas (no está en Login/Registro, por no haber sesión ni barra útil; flecha atrás oculta en Procesando/Resultados). El ⋮ superior de las cabeceras se reemplazó por el "más" inferior y se eliminó `waiting_for_card_bottom_bar.dart` (el "VOLVER" ahora lo da la barra; el pop cancela la lectura MSR en `dispose`). `flutter analyze` OK + test de humo `mobile/test/app_bottom_nav_bar_test.dart`. Alcance actualizado en `docs/alcance.md`. **2026-11-09 (ajuste de menú):** el ⋯ "más" quedó con **Consultar saldo** y **Cerrar Lote** deshabilitados (pendientes de definición con el cliente) + **Historial de ventas**; "Cambiar Contraseña" se movió al menú del ícono de usuario (`UserMenuButton`). **2026-11-09 (ajuste):** el logo se removió de **Login** (`AuthHeader(showLogo: false)`) porque esa pantalla no tiene fila de ícono de usuario y el logo ocupaba una fila extra (desborde vertical); en su lugar, Login muestra `solidaridad_logo.png` centrado (`useSolidaridadLogo: true`) reemplazando el bloque "GAS TERMINAL". Registro conserva el logo. **2026-10-09 (refactor):** el menú "⋯ Más" quedó como UI pura: `MoreMenu` ya no navega (no importa `AppRoutes`), `MoreMenu.show` devuelve `MoreMenuOption?` y la navegación vive en `HeaderMenuButton`; los 3 callbacks propagados (`onClose`/`onBalanceSelected`/`onHistorySelected`) se unificaron en un único `onSelected`. `flutter analyze` OK, `flutter test` OK (24 tests). |
| G-P2-06 | Branding (logo en cabecera) + barra inferior en pantallas interactivas | done | **2026-11-09 (mockup `mobile/assets/Screen 1.jpg`):** se registró `assets/logo.png` en `pubspec.yaml`. Nuevos widgets `mobile/lib/core/widgets/brand_logo_image.dart` (logo blanco) y `mobile/lib/core/widgets/app_bottom_nav_bar.dart` (barra fija: ← atrás | botón VENTA → `AppRoutes.saleForm` | ⋯ "más" que abre desplegable blanco vía `HeaderMenuButton`). El logo se incorporó a las cabeceras de las **13 screens interactivas con ícono de usuario** (misma línea que el ícono; en `AuthHeader` se parametrizó `showLogo`) y la barra inferior se conectó al `Scaffold` de todas las pantallas interactivas (no está en Login/Registro, por no haber sesión ni barra útil; flecha atrás oculta en Procesando/Resultados). El ⋮ superior de las cabeceras se reemplazó por el "más" inferior y se eliminó `waiting_for_card_bottom_bar.dart` (el "VOLVER" ahora lo da la barra; el pop cancela la lectura MSR en `dispose`). `flutter analyze` OK + test de humo `mobile/test/app_bottom_nav_bar_test.dart`. Alcance actualizado en `docs/alcance.md`. **2026-11-09 (ajuste de menú):** el ⋯ "más" quedó con **Consultar saldo** y **Cerrar Lote** deshabilitados (pendientes de definición con el cliente) + **Historial de ventas**; "Cambiar Contraseña" se movió al menú del ícono de usuario (`UserMenuButton`). **2026-11-09 (ajuste):** el logo se removió de **Login** (`AuthHeader(showLogo: false)`) porque esa pantalla no tiene fila de ícono de usuario y el logo ocupaba una fila extra (desborde vertical); en su lugar, Login muestra `solidaridad_logo.png` centrado (`useSolidaridadLogo: true`) reemplazando el bloque "GAS TERMINAL". Registro conserva el logo. **2026-10-09 (refactor):** el menú "⋯ Más" quedó como UI pura: `MoreMenu` ya no navega (no importa `AppRoutes`), `MoreMenu.show` devuelve `MoreMenuOption?` y la navegación vive en `HeaderMenuButton`; los 3 callbacks propagados (`onClose`/`onBalanceSelected`/`onHistorySelected`) se unificaron en un único `onSelected`. `flutter analyze` OK, `flutter test` OK (24 tests). **2026-09-22 (cierre de lote):** el ítem **Cerrar Lote** del menú quedó **habilitado** y navega a la pantalla de resumen/cierre del lote actual; ver G-P2-10. **2026-09-23:** el subtítulo del ítem pasó a "Resumen del lote actual": la pantalla es informativa y no cierra el lote. |
| G-P2-07 | Tope de DE4 y decimales de cantidad según la unidad (VE-08 / VE-09) | done | **2026-09-24 (VE-08):** tope único `9.999.999.999,99` (`MAX_AMOUNT_MINOR`) en `api/domain/money.py`, `payment-gateway/domain/amount.py` (esquema + authorize/void) y `AmountInputFormatter`. `pack_iso` valida la longitud fija de los campos ISO antes de armar la trama. **2026-09-25 (VE-09):** el formulario usa `unit` del catálogo (`unidad` entero, `m3` hasta 2 decimales). `CreateTransaction` rechaza una cantidad no entera en garrafas y tubos. `response_messages.py` y `response_mapper.py` traducen el DE39 `13` a «Monto inválido». |
| G-P2-09 | Resultado de venta sin datos y ciclo del PSDK entre lectura e impresión | done | **2026-09-28 (VE-11):** `SaleStatusScreen` sin `OperationModel` ya no se dibuja como «¡Transacción Aprobada!»: avisa que faltan datos y vuelve atrás (`Navigator.maybePop`), igual que `sale_detail_screen.dart`. Test `mobile/test/sale_status_screen_test.dart`. **2026-09-28 (VE-12):** `readCard` libera el PSDK (`cancelReadMsr` → `tearDown`) antes de devolver el resultado, y el `dispose` de la pantalla de espera solo aborta una lectura todavía en curso. Ver G-P0-06 y G-P0-07. |
| G-P2-10 | Cierre administrativo de lote y comprobante impreso | partial | **2026-11-18:** mobile imprime un único ticket de cierre mediante `ReceiptPrinter`, agrupado por producto con código, etiqueta, orden y unidad provenientes de `GET /v1/products`. Se eliminó `batchKgPerUnit`: garrafas/tubos se presentan en unidades y granel en `m3`, sin fallback para códigos ausentes ni suma de magnitudes heterogéneas. Las transacciones `VOIDED` cuentan como venta bruta y también como anulación porque la API actualiza la venta original. La respuesta propaga `closed_at` hasta `BatchCloseClosed` y el ticket usa ese instante, por lo que un reintento conserva la fecha y hora del corte; una respuesta `201` sin identificador o fecha válidos se rechaza. El catálogo se comparte mediante un store de sesión que carga luego de login/restore, refresca cada 15 minutos y se inicializa de forma diferida ante el primer acceso. Evidencia: `mobile/lib/features/{sales/data/product_catalog_store.dart,sales/data/receipt_printer.dart,sales/domain/receipt_formatter.dart,batch_close}` y tests de store, repositorio, resumen, saldo e impresión mobile. **Pendiente:** reimpresión durable después de abandonar la pantalla y consulta de cortes históricos/exportación. **2026-10-06:** se decidió no integrar el cierre ISO `0500` ni modificar `payment_processor/legacy/`: el lote es un corte administrativo persistido en `batch_closes`; `transactions.batch_close_id IS NULL` define el lote actual, `POST /v1/transactions/batch-close` lo corta con idempotencia y `GET /v1/transactions` devuelve sólo el lote vigente. El cierre forzado legacy no participa de este flujo. Última revisión: 2026-11-18. |
| G-P2-11 | Índices históricos de API ausentes de metadata ORM | open | **Detectado 2026-10-13 durante RA-04:** `alembic check` propone eliminar `ix_transaction_status_events_created_at`, `ix_transaction_status_events_transaction_id_created_at` e `ix_transactions_user_created_at` porque existen por migraciones previas pero no están declarados en los modelos SQLAlchemy. No afecta runtime ni el gate actual, pero vuelve riesgosa una futura autogeneración. El índice nuevo `ix_processor_jobs_available` sí quedó alineado entre migración y metadata. |
| G-P2-12 | Watchdog de autorizaciones antiguas sin límite por iteración | open | **2026-11-10:** la consulta usa `FOR UPDATE SKIP LOCKED` y la matriz PostgreSQL verifica exclusión entre réplicas, pero todavía carga todas las candidatas disponibles en una vuelta. Pendiente: ordenar por `authorization_last_attempt_at, id`, aplicar un límite configurable y exponer métricas de backlog/antigüedad. |

---

## Ya cubierto (referencia)

Para no reabrir gaps resueltos, mantener aquí lo cerrado con evidencia breve.

| Ítem | Notas |
|------|-------|
| Auth API (login / register / change-password + JWT) | Implementado en `api/` |
| Change-password mobile envía Bearer token | `AuthRepository.changePassword` envía `Authorization: Bearer <token>` (token desde `AuthCubit.changePassword` vía `previousUser.token`). Sin el Bearer el backend devolvía 401 y la contraseña no se actualizaba. Ver G-P0-02. |

| `POST /v1/transactions` + persistencia + llamada a gateway | Implementado en `api/` |
| `POST /v1/transactions/{tn}/void` (anulación con reingreso de tarjeta) | Implementado en `api/`; status `VOIDED`; DE62 ticket = sufijo de `transaction_number` |
| UI mobile de anulación con reingreso de tarjeta | Flujo completo: detalle → reingreso tarjeta → resultado → historial actualizado. `voidSale()` solo marca `VOIDED`/`UNKNOWN` en el historial; rechazos dejan la venta en `APPROVED` como hace la API. Ver `sales_history_screen.dart`, `sales_cubit.dart`, `void_card_screen.dart`, `void_result_screen.dart`. |
| `GET /v1/transactions` (listado paginado por terminal) | Implementado en `api/` |
| Catálogo `GET /v1/products` | Implementado en `api/` con auth Bearer; cada producto incluye `code`, `label` y el objeto `unit` con textos `singular` y `plural`. |
| Gateway `POST /v1/authorize` → ISO → authkig/mock | Implementado en `payment-gateway/` |
| Gateway `POST /v1/void` → ISO anulación (`0200`/`020000`) | Implementado en `payment-gateway/` |
| Procesador caído ≠ resultado ambiguo | Gateway: `ProcessorUnreachable` (fallo de connect) → 503; `ProcessorUnavailable` (falla tras enviar el ISO) → 502. API: 503 → `FAILED`, 502 → `UNKNOWN`. Ver `payment-gateway/infrastructure/iso/tcp_processor.py` y `api/infrastructure/payments/http_gateway.py`. |
| Validación de PAN compatible con tarjetas MOD-TDF | API y gateway validan únicamente formato numérico y longitud (13–19); no aplican Luhn. Cubierto con el PAN del POC `6063001014007403`. |
| Procesador valida terminal vigente (DE41) | `payment_processor` / authkig |
| UI mobile de login, venta, review, status, historial (mock) | `mobile/` — login y nueva venta con tamaños de inputs, selector y botón ajustados a operación POS Verifone; contrato/backend incompletos (ver P0) |
| `installation_id` unificado a terminal id (hasta 8 caracteres) en API | Lectura desde VHQ integrada en mobile. Falta validación física en V660P (G-P0-08). |
| Base URL / ambientes en mobile | `ApiConfig` con `--dart-define` en `mobile/lib/core/config/api_config.dart` |
| RegisterScreen conectado al backend | `mobile/lib/features/auth/presentation/screens/register_screen.dart` usa `BlocConsumer` + `AuthCubit.register()` |
| Status screen con 3 estados (aprobado/rechazado/error conexión POSNET) | `PaymentResult` enum + `connectionError` flag en `SaleResponse`; naranja para pérdida de conectividad POSNET |
| ProductSelector con catálogo del backend | `ProductSelector` widget consume `GET /v1/products` y muestra productos de gas (GARRAFA_10, etc.) en vez de ARS/USD. Payload de venta envía `product`. |
| Token de venta enlazado a sesión real | `sendIsoMessage()`, `fetchProducts()` y `loadHistory()` usan el token JWT desde `AuthCubit`. Ver `mobile/lib/features/sales/presentation/cubit/sales_cubit.dart`, `mobile/lib/features/sales/presentation/screens/sale_review_screen.dart`, `mobile/lib/features/sales/presentation/screens/sale_form_screen.dart`. |
| Manejo de tokens expirados (401) en mobile | `SalesRepository`/`AuthRepository` detectan 401 y propagan `SessionExpiredException`/`sessionExpired=true`; cubits emiten `SalesSessionExpired`/`AuthSessionExpired`; pantallas hacen logout y redirigen a login. Ver G-P0-17. |
| Aviso al fallar la carga de productos o historial | `DataLoadException` en lugar del catálogo fijo o del historial vacío. Aviso con REINTENTAR en el formulario y en el historial; la paginación no borra lo ya cargado. Cantidad con la unidad del catálogo. Ver G-P1-07. |
| Status history append-only (persistencia) | Tabla `transaction_status_events`; eventos en create/gateway/void e `IDEMPOTENT_HIT` en replay. Sin API. Ver G-P1-10. |
| Errores de formulario que se actualizan al escribir | Los `Form` de login, registro, cambio de contraseña, venta, ingreso manual (venta y saldo) y anulación usan `AutovalidateMode.onUserInteraction`. El mensaje rojo se recalcula al corregir el campo, sin volver a enviar. Test en `mobile/test/login_form_validation_test.dart`. |
| UX: botones atrás/cancelar y copy en español | Navegación inferior fija (`AppBottomNavBar`) con ← atrás \| VENTA (→ selección de producto/cantidad) \| ⋯ "más" (desplegable blanco: Consultar saldo navega al flujo de saldo, Cerrar Lote deshabilitado + Historial de ventas; Cambiar Contraseña en el menú del ícono de usuario) en todas las screens interactivas; logo `logo.png` en la cabecera (excepto Splash/Iniciando/Login, donde no hay ícono de usuario o no corresponde); las flechas se ocultan en Procesando/Resultados (salida por FINALIZAR/VENTA); cancelar en espera de tarjeta hace `maybePop` (dispara `cancelReadMsr`+`tearDown` en `dispose`); Tarjeta → waiting; QR aviso próximamente; mensajes sin jerga EN (Timeout/AWS/API/`e.toString()`). |


---

## Cómo actualizar este archivo

Al implementar un cambio:

1. Marcar el gap correspondiente (`open` → `partial` o `done`).
2. Ajustar la columna de evidencia (archivos, endpoints, comportamiento).
3. Si se cierra por completo, mover un resumen a **Ya cubierto** y dejar la fila
   en `done` o eliminarla si preferís historial mínimo.
4. Si aparece un gap nuevo descubierto en la implementación, agregarlo con ID
   nuevo (`G-P0-xx` / `G-P1-xx` / `G-P2-xx`) y prioridad coherente.
5. Actualizar la fecha de **Última revisión**.
