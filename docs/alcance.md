# Alcance — App Solidaridad (Terminal Comercio)

Documento de alcance funcional y de producto. Combina lo definido en la estimación
*App Solidaridad - Terminal Virtual Comercio* (Fase 0 y módulos posteriores) con el
ajuste de producto posterior: despliegue sobre **terminales Verifone físicas**.

Fuente original de estimación: discusión comercial/técnica preliminar (PDF).
Este documento es la referencia viva en el repositorio.

---

## 1. Contexto y pivot de producto

### Diseño original (estimación Fase 0)

La Fase 0 se planteó como MVP de **urgencia operativa**: ventas de gas desde una
**app móvil de comercio** sin depender de nuevas terminales físicas. El backend en
la nube actúa como terminal virtual e integra contra el procesador existente
mediante mensajería ISO.

En ese diseño, la captura de tarjeta era **ingreso manual** y el comprobante se
mostraba **en pantalla**.

### Decisión actual

El negocio decantó por **terminales Verifone**. En ese hardware no tiene sentido
entregar solo el flujo de celular del MVP:

- La justificación del dispositivo es **lectura de banda magnética** e
  **impresión de ticket** en térmica.
- El ingreso manual pasa a ser **fallback**, no el flujo principal.
- El comprobante en pantalla puede permanecer como respaldo operativo; el
  entregable principal de comprobante es el **ticket impreso**.

El backend (API → gateway ISO → procesador) sigue siendo la columna vertebral;
el cambio de producto impacta sobre todo la **capa de app / nativa**. La
lectura de banda completa PAN y vencimiento; no cambia el contrato ISO legado.

---

## 2. Alcance prioritario (MVP operable en Verifone)

Objetivo: app Android (Flutter) en terminal Verifone para venta de gas,
autorizada por el procesador existente vía ISO, con captura por banda e
impresión de ticket.

### 2.1 Aplicación mobile (comercio)

- App Android en Flutter, orientada a operación de venta en terminal.
- Login de usuario y cambio de contraseña.
- El alta de cuentas es manual en la base de datos, con comercio asignado;
  no existe registro público.
- El comercio pertenece obligatoriamente a la cuenta: el login entrega sus
  datos actuales y mobile los conserva, junto con el token y el usuario, en el
  almacenamiento seguro del dispositivo. El access token vence a los 90 días.
  Si ese `exp` ya se cumplió, el arranque no restaura la sesión. Ventas,
  comprobantes e impresión leen el store en memoria y no hacen una consulta de
  comercio en línea. Cada 15 minutos, mobile refresca ese store con
  `GET /v1/me/merchant`; ante un fallo transitorio reintenta hasta tres veces,
  conserva el último valor y espera la ventana siguiente sin mostrar un error
  al operador (solo lo registra en logs). Un 401 borra la sesión guardada y
  vuelve al login. Los datos se administran manualmente en la API y no se
  guardan como instantánea en cada venta.
- La API envía el código de comercio asociado a la cuenta al gateway para
  ventas y consultas de saldo. El gateway lo transmite en ISO DE42; las
  anulaciones y reversos consultan el comercio asociado a la cuenta de la venta.
- Identificador de terminal (`installation_id`, hasta 8 caracteres) obtenido de
  `terminal_settings.terminal_id` de VHQ en Verifone al arrancar, al volver al
  primer plano y cada 15 minutos. La app guarda el último ID válido de VHQ en
  almacenamiento seguro y lo conserva ante fallos o valores inválidos. Si
  cambia el ID, la app espera a que el operador salga del flujo de operación
  actual y pide volver a iniciar sesión. El ID activo se usa en el login y en
  los comprobantes. `INSTALLATION_ID` es la alternativa para instalaciones sin
  un ID de VHQ. El valor demo se reserva para debug/profile.
- Pantalla inicial simple orientada a la venta.
- Flujo de venta de gas:
  - selección de producto/especie (catálogo de gas);
  - ingreso de cantidad/importe según contrato vigente;
  - **lectura de banda** como flujo principal;
  - **ingreso manual** como fallback;
  - validación de la captura y envío directo al backend, sin pantalla
    intermedia de confirmación, para todos los medios de pago implementados;
  - durante el procesamiento no se puede abandonar manualmente la operación;
    Mobile consulta el estado durante hasta 30 segundos y sólo un resultado o
    ese timeout liberan la pantalla;
  - si vence la espera después de recibir un número de operación, la venta
    permanece `PENDING` en el backend y en el historial. La pantalla de
    resultado indica que no se repita esa misma venta, que puede consultarse en
    el historial y que es posible iniciar una venta independiente con otra
    `Idempotency-Key`;
  - una venta pendiente no bloquea ventas independientes. Sí bloquea el cierre
    de lote mientras su resultado todavía pueda cambiar;
  - visualización de resultado (aprobada / rechazada / error de
    comunicación o procesamiento).
- Mensajes de error comprensibles a partir de la respuesta del backend/procesador.
- **Impresión de ticket** en la térmica del Verifone al completar la operación
  (cuando corresponda).
- Una consulta de saldo aprobada imprime automáticamente un único ticket para
  el cliente con el comercio vigente de la sesión, el lote administrativo
  actual, la tarjeta enmascarada, el vencimiento y el saldo por producto en la
  unidad publicada por `GET /v1/products`: unidades para garrafas/tubos y `m3`
  para granel. No convierte ni suma cantidades heterogéneas en kg. Una consulta
  rechazada no imprime; un fallo de la térmica permite reintentar sin cambiar
  la fecha ni los datos del comprobante.
- Comprobante en pantalla (respaldo / reimpresión visual).
- Listado básico de transacciones y detalle/comprobante. Los ítems del listado y
  de la respuesta del cierre incluyen `product_label` con la etiqueta del
  catálogo. El historial muestra esa etiqueta y usa el código cuando una
  respuesta anterior no la incluye.
- Manejo básico de carga, errores y reintentos (incluida idempotencia).
- Build Android instalable en el modelo de terminal acordado.

**Branding/UX:** la UI sigue siendo Material estándar y prioriza la claridad
operativa, pero por decisión de producto (mockup `mobile/assets/Screen 1.jpg`)
las pantallas interactivas incluyen:
- el **logo de la empresa** (`mobile/assets/logo.png`, blanco sobre fondo
  naranja) en la cabecera, alineado en la misma línea que el ícono de usuario;
- una **barra de navegación inferior fija** con ← atrás, botón central
  **VENTA** (va a la pantalla de selección de producto/cantidad) y botón
  **⋯ "más"** (con la etiqueta "Más" debajo) que abre un **panel que ocupa el
  mismo cajón blanco de la pantalla** (`MoreMenu` en `core/widgets`, ancho
  100%, radio superior 24, pegado a la barra inferior; la cabecera y la barra
  quedan visibles detrás y se cierra tocando fuera o con CERRAR) con
  **Consultar saldo**, **Cerrar Lote** e **Historial de ventas** (el cierre de
  lote se describe más abajo). El
  cambio de contraseña es del menú del ícono de usuario.
  El botón central VENTA queda inactivo durante la captura y el procesamiento
  para no interrumpir la operación. En el resultado de venta permite iniciar
  otra venta; la nueva pantalla conserva el resultado anterior para poder
  volver.
- el contenido de las pantallas operativas se apoya sobre un **panel blanco a
  sangre completa** (`AppSheetPanel` en `core/widgets`) que asoma debajo de la
  cabecera con **esquinas superiores redondeadas (24dp)** y deja ver el fondo
  naranja (color de cabecera) en la franja de 10dp y detrás de la curvatura; el
  panel ocupa el 100% del ancho y termina pegado al borde superior de la barra
  inferior. Este patrón reemplaza a las tarjetas flotantes blancas con radio
  16dp y sombra sobre fondo gris `#F4F6F9`.
- el **Cierre de Lote** (menú ⋯ "más") es un **corte administrativo** de la
  terminal, no un cierre financiero contra el procesador. `GET
  /v1/transactions` muestra exclusivamente el lote vigente; `POST
  /v1/transactions/batch-close` asocia de forma atómica sus operaciones al corte
  persistido y devuelve el listado que integra el ticket impreso. Después del
  corte esas operaciones ya no aparecen en el historial actual ni se pueden
  anular desde la terminal. El botón pide confirmación y rechaza el cierre si hay
  pagos o anulaciones en recuperación (`PENDING` / `UNDER_REVIEW`), para no
  imprimir un resumen que pueda cambiar. El resumen agrupa cantidades por
  producto y conserva su unidad; no calcula un total en kg porque mezclar
  unidades y `m3` requiere una conversión de negocio no definida.
  `GET /v1/products` es la fuente de verdad del código, etiqueta, orden y
  unidad; saldo y cierre rechazan un código que no exista en ese catálogo. El
  ticket agrupa ventas brutas y anulaciones por producto; como la API representa
  una anulación cambiando la venta original a `VOIDED`, esa operación suma en
  ventas y también resta en anulaciones. La fecha y hora impresas son el
  `closed_at` persistido por la API, por lo que no cambian al reintentar la
  impresión. Los totales generales suman sólo cantidades de operaciones, no las
  magnitudes incompatibles de productos distintos (ver `docs/gaps.md`, G-P2-10).

Excepciones: la pantalla de presentación (splash), la pantalla "Iniciando"
(spinner) y **Login/Registro** no llevan la barra inferior (en auth no hay
sesión ni acción de venta; antes se mostraba deshabilitada). Además, **Login no
muestra el `logo.png` superior** (`AuthHeader(showLogo: false)`) porque esa
pantalla no tiene fila de ícono de usuario y el logo ocupaba una fila extra
(desborde vertical); en su lugar, el centro de la cabecera de Login muestra
`solidaridad_logo.png` (`useSolidaridadLogo: true`) reemplazando al bloque "GAS
TERMINAL". Registro conserva el `logo.png` y el bloque "GAS TERMINAL". Siguen
fuera de alcance la tipografía de marca, el design system y otras iteraciones
visuales más allá de lo acordado.

**Restricción de layout:** las pantallas operativas deben entrar en 360×720dp
(referencia del device de QA) **sin scroll** y sin reducir el tamaño táctil de
inputs/botones. Por eso las cabeceras del flujo se implementan como **AppBar
naranja compacto (64dp) con logo como `leading`** (widget compartido `AppHeader`
en `core/widgets`), en lugar del bloque alto naranja de 180dp, y el panel de
contenido blanco (`AppSheetPanel`) arranca debajo del AppBar a sangre completa,
sin solapes. Login/Registro conservan su
`AuthHeader` (con scroll en la card) y no llevan la barra inferior. En la barra
inferior, el botón **VENTA** es circular (58dp) con fondo naranja de cabeceras y
carrito/"VENTA" blancos, contenido dentro del menú de 64dp.

### 2.2 Backend / API pública

- API pública segura para la app. `APP_ENV` admite solo `local` y
  `production`; la documentación interactiva y OpenAPI se publican solo en
  `local`.
- Autenticación, sesión por token, cambio de contraseña.
- Validación de usuario habilitado (según política de altas).
- **Provisión de usuarios centralizada**: los usuarios (empleados) son dados
  de alta únicamente por la empresa en la base de datos, con comercio asignado;
  no existe endpoint de registro público.
- Terminal origen: el `installation_id` del login es el terminal id que se
  envía al procesador; la **alta/vigencia de terminal** la valida el procesador.
- Endpoint de registro de venta (contrato actual: `POST /v1/transactions`).
- La zona horaria operativa es `America/Argentina/Buenos_Aires`: determina el
  día de negocio de la numeración diaria y los campos locales DE12/DE13 de los
  mensajes ISO. Los timestamps persistidos y los tokens continúan en UTC.
- Endpoint de anulación de venta aprobada:
  `POST /v1/transactions/{transaction_number}/void`, con reingreso de tarjeta e
  `Idempotency-Key`. Ante un resultado ambiguo, la intención de anular se
  persiste y se recupera como una operación separada de la venta; la terminal
  consulta su estado en `GET /v1/transactions/{transaction_number}/void` en
  vez de reenviar el `0200`. El resultado ambiguo se proyecta públicamente como
  `FAILED` con `reason=UNDER_REVIEW`; el estado interno `UNDER_REVIEW` bloquea
  solo una nueva anulación de ese cupón y el cierre de lote hasta su resolución
  administrativa. Las demás ventas siguen siendo independientes. En los
  contratos de operación, `202` se reserva para el estado público `PENDING`.
  Una anulación terminal, incluido `FAILED`, responde `200`; una venta terminal
  recién creada responde `201` y su replay idempotente `200`. `5xx` queda para
  errores inesperados de la API.
- Captura de tarjeta al anular: el operador puede elegir ingreso manual o
  lectura de banda, siguiendo los flujos existentes de venta. Ambos entregan
  PAN y vencimiento al mismo endpoint de anulación.
- Validación de datos mínimos: producto/especie, importe/cantidad, datos de
  tarjeta requeridos según modo de entrada, terminal origen.
- Persistencia de la transacción, delegación al gateway, normalización de
  estados (`aprobada` / `rechazada` / `anulada` / `error` / `timeout` /
  equivalentes).
- Traducción de códigos técnicos a mensajes claros para la app.
- Endpoints de listado básico y detalle/comprobante.
- Logs básicos de auditoría y soporte (sin almacenar datos sensibles completos
  de tarjeta). Incluye historial append-only de estados de transacción en
  Postgres (`transaction_status_events`); sin exposición HTTP en esta etapa.
- Ambientes y deploy (objetivo: AWS, con conectividad segura al procesador
  on-premises).

### 2.3 Gateway de pagos / mensajería ISO

- Construcción y envío del mensaje ISO de venta al procesador.
- El transporte ISO se elige explícitamente por ambiente: `tcp` conecta con el
  autorizador y `mock` se reserva al desarrollo local (`APP_ENV=local`). Una
  configuración ausente, vacía o desconocida impide que el gateway arranque;
  nunca selecciona el mock como fallback.
- El ambiente ISO se configura por instancia con `ISO_ENVIRONMENT`: `dev`,
  `qa` (homologación) o `prod`. El gateway deriva de esa selección tanto el
  TPDU como DE24 y no acepta una selección de ambiente por operación. Los
  valores de desarrollo y homologación requieren confirmación del procesador
  y validación integral antes de operar.
- DE12/DE13 se generan en la zona horaria operativa argentina, configurable por
  ambiente, y deben permanecer alineados con el autorizador y su cierre forzado.
- Construcción y envío del mensaje ISO de anulación (`0200` / `020000`).
- Parseo de respuesta e interpretación de aprobación / rechazo / error.
- Timeouts y errores de comunicación.
- Respuesta normalizada hacia la API.
- Registro técnico request/response para soporte, sin PAN/CVV/track completos.
- Para ventas y consultas, usa el layout histórico del procesador: `DE22=0012`,
  PAN en `DE2` y vencimiento en `DE14`. No recibe ni reenvía Track 2.
- El reverso técnico `0400` se genera únicamente para un `0200` previamente
  enviado. `0410/DE39=00` se considera confirmación operativa del reverso; una
  fila `0400` sin original no afecta saldo, reportes ni cierre.
- Una autorización ambigua no se reenvía. La API registra el momento del último
  intento y difiere cualquier reverso automático durante
  `reversal_grace_seconds` (45 segundos por defecto, medidos desde el inicio del
  último intento). Este plazo reduce el
  riesgo de superponer `0200` y `0400`, pero no lo elimina porque el procesador
  legacy no ofrece cancelación, consulta de estado ni un límite de ejecución
  garantizado.
- Si la autorización obtiene un resultado definitivo antes de enviar el
  `0400`, el job de reverso queda `CANCELLED` con motivo
  `AUTHORIZATION_RESOLVED_BEFORE_REVERSAL` y no se contacta nuevamente al
  procesador. La cancelación sólo aplica mientras el reverso sigue sin enviarse.
- La política separa cuatro tiempos: presupuesto síncrono de autorización
  (`authorization_budget_seconds`), antigüedad de una autorización huérfana
  (`stale_pending_authorization_seconds`), gracia previa al `0400`
  (`reversal_grace_seconds`) y abandono de un reverso reclamado
  (`reversal_processing_timeout_seconds`). El worker durable se inicia por
  defecto con la API; puede desactivarse explícitamente para mantenimiento o
  pruebas deterministas y su salud forma parte de `/health/ready`.
- La caracterización VA-00 comprobó que el `0400/020000` del legacy vigente
  acusa `0410/00` pero no neutraliza una anulación. Una anulación ambigua queda
  en revisión operativa durable; no se reenvía desde la app ni se intenta su
  reverso automático hasta una corrección legacy aprobada y revalidada.

### 2.4 Procesador existente (on-premises)

- Sigue siendo responsable de validación de tarjeta, saldo y autorización.
- El PAN del programa usa el dígito verificador MOD-TDF del procesador; la API
  y el gateway validan formato (solo dígitos y longitud), pero no aplican Luhn.
- Valida que la terminal esté dada de alta/vigente.
- La app y la API no acceden a bases internas de usuarios/tarjetas en este MVP.
- Altas de comercios, usuarios y terminales: provisión desde central sobre
  base/configuración (no administración completa en la app).

### 2.5 Arquitectura y conectividad

```
App Flutter (Verifone)
  → API pública (cloud)
    → Gateway ISO
      → Procesador on-premises (authkig / legacy)
```

- La app no habla directo con el procesador.
- La terminal se comunica con la API pública mediante HTTPS en builds release.
  `API_BASE_URL` es obligatoria en compilación, debe ser una URL HTTPS válida y
  no puede incluir credenciales, query ni fragmento. Si falta o es inválida, la
  app queda bloqueada en una pantalla de configuración antes de crear clientes
  HTTP o mostrar el login.
- Debug y profile conservan HTTP únicamente para laboratorio. El manifest de
  release prohíbe cleartext mediante Android Network Security Configuration;
  los manifests de debug/profile lo habilitan de forma explícita.
- El gateway se conecta por TCP sin TLS a `10.64.16.197:4452`, un ruteador
  privado indicado por el procesador. El acceso queda restringido entre los
  security groups y el NII del TPDU selecciona el ambiente; el cifrado y la
  autenticación TLS no se aplican a ese tramo. Pendiente desplegar y validar
  el recorrido ISO de extremo a extremo.
- En esta etapa, API, gateway y RDS comparten la VPC `10.64.16.0/20` en
  `us-east-2`, con tres AZ, una instancia fck-nat `t4g.nano` y Elastic IP fija
  de salida. Separar una VPC central de conectores es una evolución futura.
- La API es una tarea ECS privada con RDS PostgreSQL privado y se expone a las
  terminales únicamente por ALB HTTPS. El gateway es privado y se resuelve como
  `payment-gateway.integrations.internal`; solo acepta tráfico de la API. Los
  health checks verifican `/ping` del proceso HTTP y no dependen de PostgreSQL
  ni del procesador. Los secretos viven en Secrets Manager y los PEM no se
  versionan. Para no abrir salida general, las tareas usan endpoints privados
  para ECR, S3, CloudWatch Logs y Secrets Manager.
- La tarjeta simulada de banda está disponible en debug y profile mediante
  `USE_MSR_MOCK`. El APK de release excluye la tarjeta y la lectura devuelve
  un error si se activa ese flag.

---

## 3. Aclaraciones de producto acordadas

| Tema | Definición |
|------|------------|
| `installation_id` | Es el ID de terminal del procesador (hasta 8 caracteres), provisionado en VHQ para Android y almacenado localmente. Un cambio de ID exige iniciar una nueva sesión. |
| Alta de terminal | La valida el procesador en la autorización. |
| Captura principal | Lectura de banda en Verifone. |
| Captura fallback | Ingreso manual. |
| Contrato de captura | Ambos flujos envían PAN y vencimiento (`YYMM`) a la API. La banda es un mecanismo de autocompletar esos datos; `entry_mode` y Track 2 no forman parte del contrato HTTP ni del mensaje ISO. |
| Confirmación de venta | No hay pantalla intermedia: una captura válida por banda o ingreso manual inicia el cobro y abre **Procesando Transacción**. Los medios futuros deben conservar el mismo comportamiento. |
| Comprobante principal | Ticket impreso en térmica. |
| Comprobante secundario | Visualización en pantalla / historial. |
| Moneda/producto | Catálogo de productos de gas del backend (no ARS/USD genéricos del borrador mobile). Cada producto informa su unidad de medida con textos `singular` y `plural`: `unidad`/`unidades` para garrafas y tubos, y `m3`/`m3` para granel. Mobile carga el catálogo al iniciar o restaurar una sesión, lo mantiene en un store de sesión con refresco cada 15 minutos y fuerza una carga al primer acceso si todavía no fue inicializado. |

---

## 4. Fuera del MVP inmediato (módulos posteriores del PDF)

Siguen siendo opcionales y no necesariamente secuenciales. No bloquean el MVP
Verifone salvo que se prioricen aparte.

### 4.1 App de usuario + flujo QR (~100–140 h en estimación)

- App de usuario final, escaneo de QR cerrado generado por comercio.
- Adaptación de backend/servicio QR existente.
- Historial y comprobantes del canal usuario.

### 4.2 App web de observabilidad (~100 h)

- Consulta operativa interna: filtros por fecha, comercio, usuario, especie,
  estado, código de respuesta; detalle y métricas básicas.
- No reemplaza reportes/conciliación del procesador ni administración completa
  de altas.

### 4.3 Extras de captura / plataformas

- OCR / foto de tarjeta (~20 h estimadas).
- NFC (estimación a determinar tras validación técnica; no es contactless POS).
- Soporte iOS (~60 h estimadas; Fase 0 prioriza Android/terminal).

---

## 5. Estimación de referencia (PDF, Fase 0 original)

La estimación preliminar de Fase 0 (terminal *virtual* + ingreso manual) fue:

| Componente | Horas |
|------------|------:|
| App Flutter comercio | 80 |
| Sistema de pagos / ISO | 40 |
| Backend API mobile | 40 |
| Integración, QA, deploy, puesta en marcha y reuniones | 40 |
| **Total Fase 0** | **200** |

Esa cifra **no incluye** el delta de producto Verifone (SDK/banda, impresión
térmica, entry mode ISO, build/empaquetado para el modelo de terminal). Ese
delta debe estimarse aparte cuando se fije modelo Verifone y SDK disponibles.

---

## 6. Criterios de aceptación del MVP actual

1. Un operador puede autenticarse en la terminal y operar ventas de gas.
2. La captura principal es por banda; el manual funciona como respaldo.
3. La operación llega al procesador vía API + gateway ISO con terminal válida.
4. El resultado se muestra en UI con mensaje claro.
5. Se imprime ticket en la térmica cuando la operación lo requiere.
6. Existe historial/detalle consultable desde la app (backed por API).
7. No se persisten PAN/CVV/track completos en API ni gateway.
