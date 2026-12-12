# Protocolo WebSocket de aulaQuiz v1

Una conexión a `/ws` del mismo origen por cliente. Todos los mensajes de
aplicación son objetos JSON de texto con `type`, `ts` (Unix ms del emisor)
y `payload` (objeto). El reloj del servidor determina la validez y el puntaje.
Los valores de credenciales de los ejemplos son ficticios.

```json
{"type":"student.join","ts":1717000000000,"payload":{"roomCode":"AB23","nickname":"Ana"}}
```

El primer mensaje identifica el rol mediante creación, ingreso o reconexión.
Después, el servidor determina la sala y la identidad por la conexión.
Ningún mensaje puede cambiar de sala, indicar el tenant o actuar por otro
alumno. Para volver a ingresar se abre una conexión nueva.

## Estado del transporte en el servidor base

Por ahora `/ws` acepta el handshake del mismo host y procesa las tramas de
control. Si se define `ALLOWED_ORIGIN`, también exige ese valor exacto de
`Origin`. Los mensajes de juego de las secciones siguientes quedan para la
implementación de salas. En esta etapa enviar datos cierra la conexión con
1008. Al recibir SIGINT o SIGTERM el servidor envía el cierre 1001 y espera
hasta cinco segundos en total para terminar HTTP y WebSocket.

## Cliente → servidor

| Mensaje | Campos de `payload` | Resultado |
|---|---|---|
| `teacher.create` | `accessToken`, secreto de instancia | `teacher.created` con código, token de sala y estado de lobby |
| `teacher.reconnect` | `teacherToken` | `room.snapshot` docente |
| `student.join` | `roomCode`, `nickname`, `email` opcional, también admite `null` en email | `student.joined` con identidad, token y estado |
| `student.reconnect` | `sessionToken` | `room.snapshot` propio |
| `teacher.start` | `{}` | Primera `question.show` desde el lobby |
| `student.answer` | `questionId`, `optionId` | `answer.ack` solo al emisor |
| `teacher.closeQuestion` | `questionId` | `question.results` si la pregunta sigue abierta |
| `teacher.advance` | `questionId` | Desde resultados, `question.show` o `session.finished` |
| `teacher.close` | `{}` | `room.closed` y fin de las conexiones de la sala |

El servidor valida `accessToken` contra `TEACHER_TOKEN` antes de crear una sala.
Solo admite una sala activa por instancia y un quiz cargado desde `QUIZ_PATH`.
El código tiene cuatro caracteres alfanuméricos, excluye `0`, `O`, `1` e `I`
y se compara sin distinguir mayúsculas. La capacidad es 200 alumnos más el
docente. Una sesión de alumno en gracia conserva su plaza. Una reconexión
no crea una nueva alta ni consume una plaza.

### Validación de nickname

Aplicar `strings.TrimSpace`. Admitir 1–20 puntos de código, letras Unicode
(`\p{L}`), números (`\p{N}`), espacio, `-`, `_` y `.`. Rechazar entradas
vacías, emojis y símbolos de formato. Mostrar el nombre como texto plano.
El servidor resuelve repeticiones con `strings.EqualFold` y sufijos sucesivos
sin reutilizarlos (`Ana`, `ana (2)`). Validar la entrada antes del sufijo.
Ver [ADR-0013](../03-adr/ADR-0013-identidad-del-alumno.md).

### Creación e ingreso

```json
{"type":"teacher.create","ts":1716999999900,"payload":{"accessToken":"ejemplo-instancia"}}
```

```json
{
  "type":"teacher.created","ts":1716999999950,
  "payload":{
    "roomCode":"AB23","teacherToken":"ejemplo-sala",
    "snapshot":{"roomCode":"AB23","phase":"lobby","participants":0,"teacherConnected":true,"self":{"role":"teacher"}}
  }
}
```

```json
{
  "type":"student.joined","ts":1717000000010,
  "payload":{
    "studentId":"s_abc","nickname":"Ana","avatarSeed":"ana-7f3a",
    "sessionToken":"ejemplo-alumno",
    "snapshot":{
      "roomCode":"AB23","phase":"lobby","participants":1,"teacherConnected":true,
      "self":{"role":"student","studentId":"s_abc","nickname":"Ana","avatarSeed":"ana-7f3a","score":0,"rank":null}
    }
  }
}
```

`snapshot` tiene la misma estructura que el payload de `room.snapshot`.
Cada cliente guarda en `localStorage` únicamente su propio token de reconexión
para esa sala. El secreto de instancia no se devuelve. La semilla deriva
del nombre resuelto. El email no se usa para buscar o recuperar sesiones.

## Control de la partida

| Fase actual | Acción válida | Nueva fase | Evento para la sala |
|---|---|---|---|
| `lobby` | `teacher.start` | `question_open` | `question.show` |
| `question_open` | `teacher.closeQuestion` o vencimiento | `question_closed` | `question.results` |
| `question_closed` | `teacher.advance`, quedan preguntas | `question_open` | `question.show` |
| `question_closed` | `teacher.advance`, última pregunta | `finished` | `session.finished` |
| Cualquier fase activa | `teacher.close` | Sala eliminada | `room.closed` |

**Cerrar pregunta** deja los resultados visibles hasta **Siguiente**. El
servidor comprueba la fase y el ID en la misma operación que la transición.
Un temporizador obsoleto no hace nada. Un comando duplicado, fuera de fase
o para otra pregunta recibe `invalid_state` sin cambiar la sala. Si coinciden
el reloj y el cierre manual se publica un único resultado. El temporizador
nunca abre automáticamente la siguiente pregunta.

### Respuesta y confirmación

```json
{"type":"student.answer","ts":1717000002200,"payload":{"questionId":"q1","optionId":"b"}}
```

```json
{"type":"answer.ack","ts":1717000002250,"payload":{"accepted":true}}
```

```json
{"type":"answer.ack","ts":1717000021000,"payload":{"accepted":false,"reason":"question_closed"}}
```

Aceptar respuestas solo para la pregunta abierta con `startsAt ≤ receivedAt < endsAt` y antes
del cierre manual efectivo. Al alcanzar `endsAt` se cierra aunque el callback
del temporizador se demore. El servidor ordena las operaciones de la sala.
Una respuesta posterior al cierre o para otra pregunta recibe `question_closed`.
Una opción inexistente en la pregunta abierta recibe `invalid_option`.
Un rechazo conserva la última respuesta válida. Cada aceptación reemplaza
opción y tiempo anteriores. Para el puntaje se usa la duración original,
incluso si hay cierre anticipado. Al cerrar se consolida una sola respuesta
por alumno. Ninguna confirmación se retransmite a otros participantes.

## Estado y eventos del servidor

### `room.snapshot`

Al reconectar, reemplazar la vista local completa. `participants` cuenta las
plazas ocupadas y `teacherConnected` permite recuperar el aviso de desconexión.
En el lobby se actualiza el conteo con snapshots por rol, agrupando cambios
concurrentes. No incluir listas de personas, correos, tokens ni respuestas ajenas.
`self` docente contiene solo `role: "teacher"`. Para el alumno, `rank` vale
`null` hasta que exista clasificación.

```json
{
  "type":"room.snapshot","ts":1717000003000,
  "payload":{
    "roomCode":"AB23","phase":"question_open","participants":2,"teacherConnected":true,
    "question":{
      "id":"q1","index":0,"total":10,
      "text":[{"t":"text","c":"¿Qué comando lista archivos?"}],
      "options":[
        {"id":"a","text":[{"t":"code","c":"cd"}]},
        {"id":"b","text":[{"t":"code","c":"ls"}]}
      ],
      "startsAt":1717000001000,"endsAt":1717000021000
    },
    "self":{"role":"student","studentId":"s_abc","nickname":"Ana","avatarSeed":"ana-7f3a","score":0,"rank":null,"optionId":"b"},
    "leaderboard":[]
  }
}
```

| Fase | Campos adicionales al estado común |
|---|---|
| `lobby` | Ninguno. Mostrar solo el contador y la vista propia. |
| `question_open` | `question`, `leaderboard` y `self.optionId` del alumno (última opción válida o `null`). Sin solución ni distribución. |
| `question_closed` | Conservar los campos de pregunta y añadir `results` con `questionId`, `correctOptionId` y `counts`. Usar el ranking consolidado. |
| `finished` | `podium` y resultado final propio en `self`. |

### `question.show` y contenido

El payload es el objeto `question` del ejemplo. `index` comienza en cero,
`total` es el número de preguntas y los tiempos son Unix ms del servidor.
Al cambiar de pregunta se limpia la selección anterior. Los campos `text`
de preguntas y opciones son arrays de nodos planos del AST (ADR-0010).

| `t` | Contenido |
|---|---|
| `text` | `c` contiene texto plano. Renderizar cada `\n` como salto de línea. |
| `bold`, `italic`, `code`, `codeblock` | Texto en `c`, preservando saltos en bloques |
| `link` | Texto en `c` y `href` validado en el servidor, solo HTTP o HTTPS |

Sin nodos anidados, HTML ejecutable ni Markdown sin procesar. Los títulos
y apodos son texto plano. Crear nodos DOM, nunca usar `innerHTML`.

### Ranking, resultados y podio

Las entradas públicas contienen solo `nickname` resuelto, `score` y `rank`
(desde 1). La clasificación pública se limita al top 5 y el podio al top 3.
Cada alumno recibe además su propio `self` con `score` y `rank`. El docente
recibe la vista agregada sin posición personal.

- `leaderboard.update` lleva `leaderboard` y `self`. Durante la pregunta,
  dejar al menos 500 ms entre actualizaciones. Calcular sobre la última
  respuesta válida sin acumular puntos por reintentos.
- `question.results` incluye todos los IDs de opción con sus conteos, incluso
  ceros. El alumno recibe también su selección final o `null` en `self.optionId`.
- `session.finished` lleva `podium` y `self`. El podio permanece hasta el cierre.

```json
{
  "type":"question.results","ts":1717000021000,
  "payload":{
    "questionId":"q1","correctOptionId":"b","counts":{"a":0,"b":1},
    "leaderboardTop":[{"nickname":"Ana","score":1469,"rank":1},{"nickname":"Beto","score":0,"rank":2}],
    "self":{"score":1469,"rank":1,"optionId":"b"}
  }
}
```

### Reconexión, reemplazo y cierre

- Ping cada 20 s. Sin pong en 40 s, declarar la desconexión. El alumno
  conserva la sesión durante los 60 s siguientes. Al cumplirse el plazo,
  invalidar su token y liberar la plaza. Reintentar desde 500 ms con
  espera exponencial limitada a 5 s.
- `teacher.disconnected` y `teacher.reconnected` llevan `{}` y se envían
  a los alumnos. El reloj sigue corriendo. El `teacherToken` vale hasta
  `teacher.close`, sin plazo de gracia. Al volver, el docente recibe el
  snapshot correspondiente a la fase vigente.
- Para ambos roles una reconexión válida reemplaza la conexión anterior
  (ADR-0011). Intentar enviar `session.takeover` con
  `{"reason":"nueva_conexion_detectada"}` y cerrar la anterior con código
  4000 y razón `session.takeover`. Cualquiera de las señales detiene sus
  reintentos. La conexión reemplazada no puede modificar la sala.
- `room.closed` lleva `{}`. Mostrar el cierre y dejar de reconectar. Invalidar
  los tokens de sala y liberar el estado individual sin esperar la operación
  de estadísticas. Si se perdió el evento, el token recibe `session_expired`.
  El reporte docente queda fuera del flujo WebSocket de juego (RF-17).

### Errores

```json
{"type":"error","ts":1717000000050,"payload":{"code":"session_expired","message":"La sesión ya no está vigente."}}
```

| `error.payload.code` | Significado |
|---|---|
| `room_not_found` | Código inexistente |
| `room_full` | No hay plaza para otra alta |
| `room_active` | Ya hay una sala activa en la instancia |
| `nickname_invalid` | El nombre ingresado no cumple el formato |
| `session_expired` | Token de reconexión desconocido, vencido o de sala cerrada. Detener reintentos. |
| `not_teacher` | Credencial de instancia inválida o acción docente desde una conexión de alumno |
| `invalid_state` | Comando fuera de fase, para otra pregunta o intento de volver a asociar la conexión |

Las acciones docentes sin autorización siempre reciben `not_teacher`.
Los rechazos de respuesta se indican en `answer.ack.reason`. El máximo
entrante es 4 KB. En la cola de 32 mensajes por cliente descartar primero
actualizaciones de ranking antes que eventos de control.
