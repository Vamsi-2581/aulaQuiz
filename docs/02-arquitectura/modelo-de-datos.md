# Modelo de datos

El estado individual vive en memoria y se descarta al cerrar la sala.
Solo los agregados y sus metadatos se conservan para el reporte.

## `Room`

```go
type Room struct {
    Code         string
    Teacher      *Client
    TeacherToken string // reconexión de sala, independiente de TEACHER_TOKEN
    Students     map[string]*Client  // key: studentId
    Phase        Phase               // lobby | question_open | question_closed | finished
    Quiz         *Quiz
    CurrentIndex int
    CurrentQuestion *Question
    Answers      map[string]Answer   // key: studentId, de la pregunta actual
    Scores       map[string]int      // key: studentId
    StartedAt    time.Time // inicio de la partida
    QuestionStartsAt time.Time
    QuestionEndsAt time.Time
    broadcast    chan []byte
    mu           sync.RWMutex
}

type Client struct {
    ID          string       // s_<8 hex> o t_<8 hex>
    Role        Role         // teacher | student
    Nickname    string
    Email       string       // opcional, vacío si no se proveyó
    AvatarSeed  string       // derivado del nickname
    SessionToken string      // solo alumnos
    Conn        *websocket.Conn
    Send        chan []byte
    ConnectedAt time.Time
    LastSeen    time.Time
}

type Quiz struct {
    ID        string
    Title     string
    Version   int
    Questions []Question
}

type Question struct {
    ID            string
    Text          []Node
    Options       []Option   // 2 a 4 opciones
    CorrectID     string
    DurationMs    int        // ventana de respuesta
}

type Option struct {
    ID   string
    Text []Node
}

type Answer struct {
    StudentID string
    OptionID  string
    At        time.Time  // reloj del servidor
    Elapsed   time.Duration
}
```

`Node` representa un nodo plano del AST definido en el [protocolo](protocolo-websocket.md).
Estos tipos ilustran el estado lógico. La sesión sobrevive a la conexión física.

## Índices y búsquedas

- Indexar alumnos, respuestas y puntajes por `studentId`. Mantener por separado
  el índice efímero de tokens de reconexión y el contador de altas por apodo
  base equivalente (ADR-0013). Nunca buscar alumnos por email.
- Reemplazar la última respuesta válida y su tiempo para cada alumno. Al
  consolidar la pregunta, conservar los agregados en memoria para el reporte
  y el resultado propio necesario para reconectar.
- Una reconexión cambia la conexión. No reinicia el puntaje ni las respuestas.

## Ciclo de vida

`teacher.create` abre el lobby. `teacher.start` abre la primera pregunta
(índice 0). El vencimiento o `teacher.closeQuestion` deja la sala en resultados.
`teacher.advance` abre la siguiente o pasa a `finished`. `teacher.close` libera
la sala e invalida los tokens. Ver [transiciones](protocolo-websocket.md#control-de-la-partida).

## Estadísticas de cierre (ADR-0014)

Ver [SQL objetivo](../../database/schema.expected.sql) y [pruebas](../../database/README.md).

Cada instancia tiene una base PostgreSQL propia. Todas las tablas incluyen
`tenant_id` (texto). El servidor obtiene su valor del contexto, `default` en v1.
Los identificadores de quiz y sesión son UUID internos. Un quiz corresponde
a una versión inmutable del archivo para interpretar las opciones del reporte.

| Tabla | Claves y relaciones | Otros campos |
|---|---|---|
| `tenants` | PK `tenant_id` | `name` |
| `quizzes` | PK `(tenant_id, id)`, FK a `tenants` | `title`, `version`, `file_hash` |
| `game_sessions` | PK `(tenant_id, id)`, FK `(tenant_id, quiz_id)` a `quizzes` | `started_at`, `finished_at`, `participants` |
| `question_stats` | PK `(tenant_id, session_id, question_index)`, FK `(tenant_id, session_id)` a `game_sessions` con borrado en cascada | `question_id`, `correct_count`, `total_answers`, `avg_elapsed_ms`, `option_counts` |

El operador provisiona el tenant antes del uso. La transacción de cierre
registra la versión del quiz si falta y guarda la sesión y sus preguntas.
Los tiempos de inicio y fin son `TIMESTAMPTZ`. Los conteos por opción son
un objeto `JSONB` con los IDs de opción como claves. Solo cuenta la última
respuesta aceptada por alumno y pregunta. Los conteos son no negativos,
suman el total de respuestas y los aciertos no pueden superar ese total.
Sin respuestas, el promedio es nulo. La sesión se identifica por su UUID,
incluso si se reutiliza el código de sala.
