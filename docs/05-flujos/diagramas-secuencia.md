# Diagramas de secuencia

Ver [contrato de mensajes](../02-arquitectura/protocolo-websocket.md).
Las flechas a alumnos representan vistas por conexión, con datos propios y agregados.

## Alta y partida

```mermaid
sequenceDiagram
    participant D as Docente
    participant S as Servidor
    participant A as Alumnos
    D->>S: teacher.create
    S-->>D: teacher.created
    A->>S: student.join
    S-->>A: student.joined (solo al emisor)
    S-->>D: room.snapshot (conteo)
    S-->>A: room.snapshot (conteo y vista propia)
    D->>S: teacher.start
    S-->>D: question.show
    S-->>A: question.show
    loop Mientras la pregunta esté abierta
        A->>S: student.answer
        S-->>A: answer.ack (solo al emisor)
    end
    Note over S,A: leaderboard.update con al menos 500 ms entre envíos
    alt Cierre manual
        D->>S: teacher.closeQuestion
    else Vencimiento
        S->>S: endsAt
    end
    S-->>D: question.results
    S-->>A: question.results
    Note over D,A: El docente comenta los resultados
    D->>S: teacher.advance
    alt Quedan preguntas
        S-->>D: question.show
        S-->>A: question.show
    else Última pregunta
        S-->>D: session.finished
        S-->>A: session.finished
        D->>S: teacher.close
        S-->>D: room.closed
        S-->>A: room.closed
    end
```

## Recuperación

```mermaid
sequenceDiagram
    participant D as Docente
    participant S as Servidor
    participant A as Alumno
    Note over S,A: Corte del alumno
    A->>S: student.reconnect
    alt Antes de 60 s con token válido
        S-->>A: room.snapshot
    else Sesión expirada
        S-->>A: error (session_expired)
    end
    Note over D,S: Corte del docente con alumnos conectados
    S-->>A: teacher.disconnected
    Note over S,A: El reloj sigue y los resultados esperan el avance
    D->>S: teacher.reconnect
    alt Sala vigente y token válido
        S-->>D: room.snapshot
        S-->>A: teacher.reconnected
    else Sala cerrada o token inválido
        S-->>D: error (session_expired)
    end
```
