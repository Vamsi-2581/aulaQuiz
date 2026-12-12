# Modelo de tenant y aislamiento

Documento de referencia. Si vas a tocar persistencia, autenticación o
aislamiento de datos, leé esto primero. Si algo acá contradice al código,
**gana este documento** (y hay que corregir el código).

En este documento, Fase 1 y Fase 2 indican etapas de aislamiento (v1 y
futuro multi-tenant). Son independientes de los hitos de desarrollo en GitHub.

## TL;DR

- **Fase 1 es single-tenant con `tenant_id = "default"`.** Un docente, una
  sala activa, un quiz en curso.
- **El esquema PostgreSQL incluye `tenant_id` desde el día uno**, aunque valga
  `"default"`. Es la inversión que hace que Fase 2 no sea una reescritura.
- **Hot path intacto:** el estado de sala vive en memoria (ADR-0004). PostgreSQL
  se toca solo en bordes (cierre de sala, reportes).
- **Cero datos de alumnos persistidos.** Solo agregados por pregunta.
- **Aislamiento entre alumnos** se hace por asociación de conexión WebSocket
  a una sala, no por un campo que el cliente pueda cambiar.
- **Autenticación docente:** token estático en Fase 1, OAuth en Fase 2.
  La interfaz `Authenticator` es estable.
- **Una base PostgreSQL exclusiva por instancia en v1** (ADR-0014).
  Compartir una instancia entre tenants queda pendiente de otro ADR.

## Qué es un tenant en aulaQuiz

Un **tenant** es una unidad de aislamiento lógico. Agrupa:

- Un conjunto de quizzes.
- Un conjunto de estadísticas de partidas.
- (En Fase 2) Un docente o un grupo de docentes (cohorte, cátedra, facultad).

En Fase 1 hay **un solo tenant**, con `tenant_id = "default"`. La UI y la API no permiten elegirlo.

En Fase 2, cada docente autenticado por OAuth pertenece a uno o más tenants.
El `tenant_id` se resuelve a partir de la identidad del docente y baja por
`context.Context` hasta el repositorio.

## Principio rector

> El `tenant_id` **nunca** viene del cliente. Siempre viene del contexto,
> inyectado por el middleware a partir de la sesión autenticada (o
> `"default"` en Fase 1).

Esto aplica a:
- Queries de lectura (reportes).
- Queries de escritura (cierre de sala).
- Selección de datos dentro del repositorio de estadísticas.
- Carga de quizzes (un directorio por tenant en Fase 2).

Ningún mensaje WebSocket lleva `tenant_id`. Ninguna URL lo lleva como query
param. Si un día hace falta exponerlo en la API, se hace como path param
validado contra la sesión, nunca como algo que el cliente elige libremente.

## Modelos de despliegue

En v1 la instancia alojada y la instalación propia tienen las mismas garantías.
Cada una usa su propia base y credenciales. Solo un docente recibe el token de
esa instancia. Un host compartido no habilita compartir ni el token ni la base.
Ver [despliegue](despliegue.md).

## Aislamiento de datos

### Entre alumnos (Fase 1 y Fase 2)

- Cada conexión WebSocket está asociada a **una sala** (`roomCode`) y a un
  `sessionToken` en el momento del `student.join`.
- El servidor **enruta por la asociación en el hub**, no por un campo del
  mensaje. Un alumno no puede cambiar de sala enviando un `roomCode` distinto:
  su conexión ya está atada a la sala en la que hizo join.
- El servidor **nunca** retransmite respuestas individuales de un alumno a
  otro (ADR-0007). El único dato que cruza entre alumnos es el ranking
  agregado (top 5 o podio). Cada alumno recibe su posición y selección en privado.
- El `sessionToken` se genera con `crypto/rand` (UUID v4 o equivalente), no
  es predecible y no se comparte.

### Entre tenants

En v1 cada repositorio se conecta únicamente a la base de su instancia.
Las lecturas filtran por el tenant del contexto y las escrituras lo incluyen
en cada fila. Las claves compuestas impiden enlazar filas de tenants distintos.
Ver [modelo de datos](modelo-de-datos.md). Antes de operar varios tenants en
una instancia hay que evaluar bases separadas, esquemas o políticas de aislamiento
por fila, con pruebas de lectura, escritura, restauración y migración.

## Autenticación docente

### Fase 1 — Token estático

- `TEACHER_TOKEN` por variable de entorno.
- El docente lo ingresa en `/teacher`. El servidor valida `accessToken` al
  recibir `teacher.create` por WSS, antes de conceder el rol. No ponerlo
  en la URL ni incluirlo en respuestas o logs.
- El panel guarda en `localStorage` el `teacherToken` devuelto por
  `teacher.created`, válido solo para reconectar a esa sala. Tras el cierre,
  el reporte requiere autenticación de instancia (RF-17).

### Fase 2 — OAuth

- Recomendado: [`goth`](https://github.com/markbates/goth), soporta Google,
  Azure AD, GitHub y cualquier proveedor OIDC.
- Flujo: `/auth/<provider>` → callback → sesión con `teacher_id` →
  `tenant_id` resuelto desde una tabla `teacher_tenants` (o uno-a-uno si cada
  docente es su propio tenant).
- El `teacher_id` y `tenant_id` se inyectan en el `context.Context` de cada
  request HTTP y de cada conexión WebSocket.

### La interfaz `Authenticator`

```go
type Authenticator interface {
    // Authenticate recibe el token de sesión (o cookie, o header) y devuelve
    // el tenant_id asociado, o error si no es válido.
    Authenticate(ctx context.Context, token string) (tenantID string, err error)
}
```

- Fase 1: implementación `StaticToken` que devuelve `"default"` si el token
  matchea `TEACHER_TOKEN`.
- Fase 2: implementación `OAuthSession` que lee la cookie de sesión y resuelve
  `tenant_id`.

El resto del código **no sabe** qué implementación está activa. Solo usa
`Authenticator`.

## Qué se persiste y qué no

| Dato | ¿Se persiste? | Dónde | Por qué |
|---|---|---|---|
| Sala activa (respuestas, ranking, timer) | No | Memoria | Hot path (ADR-0004) |
| Participantes por partida (cantidad) | Sí | PostgreSQL | Estadística pedagógica |
| Aciertos por pregunta | Sí | PostgreSQL | Estadística pedagógica |
| Distribución de respuestas por opción | Sí | PostgreSQL | Estadística pedagógica |
| Tiempo promedio de respuesta por pregunta | Sí | PostgreSQL | Estadística pedagógica |
| `student_id` | **Nunca** | — | ADR-0005 |
| `nickname` | **Nunca** | — | ADR-0005 |
| `email` | **Nunca** | — | ADR-0005 |
| IP del alumno | **Nunca** | — | ADR-0005 |
| Identidad del docente | Fase 1: no. Fase 2: sí (OAuth) | PostgreSQL (`teachers`) | Necesaria para multi-tenant |

## Checklist de migración a Fase 2

- [ ] Aprobar un ADR de aislamiento y otro de autenticación antes de incorporar dependencias.
- [ ] Resolver el tenant desde la sesión docente y separar la carga de quizzes.
- [ ] Migrar `default` al primer tenant con copia y restauración probadas.
- [ ] Probar que un docente no pueda leer ni modificar datos de otro tenant.

## Criterios para decidir el pasaje a Fase 2

No migrar antes de tiempo. Los disparadores concretos son:

1. **Más de un docente quiere usar la instancia** y compartir estadísticas
   por cátedra.
2. **Los backups por instancia se vuelven inmanejables** (>5 tenants en una
   instancia, o necesidad de backups coordinados).
3. **Un docente pide ver estadísticas agregadas** de varias cohortes suyas.
4. **El piloto validó** latencia, red y experiencia. Sin piloto exitoso, no
   hay Fase 2.

Si ninguno de estos se cumple, mantener una instancia por docente es más simple, más barato
y más seguro.

## Lo que este documento NO cubre

- Modelo freemium / monetización: decisión de producto, no de arquitectura.
  Si se decide, se documenta en un ADR nuevo.
- Aislamiento entre docentes dentro de un mismo tenant (ej. co-docencia):
  no está en el alcance de Fase 2; si aparece la necesidad, se documenta.
- Política de cifrado en reposo del proveedor.
- Auditoría de accesos: no está en alcance. Si se necesita, va a un ADR.
