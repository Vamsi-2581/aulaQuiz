# Modelo de datos

El estado individual vive en memoria y se descarta al cerrar la sala.
Solo los agregados y sus metadatos se conservan para el reporte.

## `Room`

```go
type Room struct {
    Code         string
    Teacher      *Client
    Students     map[string]*Client  // key: studentId
    Phase        Phase               // lobby | question_open | question_closed | finished
    Quiz         *Quiz
    CurrentIndex int
    CurrentQuestion *Question
    Answers      map[string]Answer   // key: studentId, de la pregunta actual
    Scores       map[string]int      // key: studentId
    StartedAt    time.Time
    QuestionEndsAt time.Time
    broadcast    chan []byte
    mu           sync.RWMutex
}

Client
go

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

Question / Quiz
go

type Quiz struct {
    ID        string
    Title     string
    Questions []Question
}

type Question struct {
    ID            string
    Text          string
    Options       []Option   // 2 a 4 opciones
    CorrectID     string
    DurationMs    int        // ventana de respuesta
}

type Option struct {
    ID   string
    Text string
}

Answer
go

type Answer struct {
    StudentID string
    OptionID  string
    At        time.Time  // reloj del servidor
    Elapsed   time.Duration
}
```

## Índices y búsquedas

    Alumnos por studentId: mapa directo.

    Alumnos por nickname: mapa auxiliar para detectar duplicados en join.

    Alumnos por sessionToken: mapa auxiliar para reconexión.

    No se indexa por email: es opcional y no se usa para lookup.

Ciclo de vida

    hub.Create() → room vacía.

    teacher.join → setea Teacher.

    student.join × N → llena Students.

    teacher.start → Phase = question_open, CurrentIndex = 0.

    ... preguntas ...

    teacher.advance en la última → Phase = finished, emite podio.

    teacher.close → hub.Delete(code), conexiones cerradas, memoria liberada.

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
