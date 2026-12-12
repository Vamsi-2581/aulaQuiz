# Glosario

- **Sala (Room):** instancia de una partida, identificada por un código de 4
  caracteres. Vive en memoria del servidor mientras está activa.
- **Docente (Teacher):** cliente con rol de orquestador. Crea la sala, inicia
  la partida, avanza preguntas, la cierra.
- **Alumno (Student):** cliente que se une a la sala, responde preguntas y
  recibe puntaje.
- **studentId:** clave opaca del servidor para la sesión de un alumno en la sala.
- **Nickname:** nombre ingresado (1–20 caracteres). Puede repetirse. El servidor
  conserva las mayúsculas y agrega sufijos sucesivos a las colisiones, por
  ejemplo `Ana` y `ana (2)`. El nombre resuelto determina el avatar (ADR-0013).
- **TeacherToken:** token de reconexión válido hasta el cierre de esa sala.
  `TEACHER_TOKEN` es el secreto para autenticar al docente en la instancia.
- **Email institucional:** dato opcional del alumno. No se valida ni se usa
  para lookup.
- **AvatarSeed:** cadena derivada del nickname que determina el avatar.
- **SessionToken:** token emitido al alumno en el join. Permite reconectar
  dentro del período de gracia.
- **Snapshot:** vista de la sala para un destinatario. Se entrega al ingresar o crear la sala y se recupera con `room.snapshot` al reconectar.
- **Broadcast agregado:** estrategia de emisión en la que el servidor agrega
  el estado y distribuye resultados comunes con los datos propios de cada destinatario por separado.
- **Ventana de respuesta:** intervalo durante el cual se aceptan respuestas
  para una pregunta. Empieza en `startsAt` y termina al cerrar manualmente o al llegar a `endsAt`, lo que ocurra primero.
- **Bonus por velocidad:** puntaje adicional que decrece linealmente desde el
  inicio de la ventana hasta el vencimiento previsto (`endsAt`).

## Fórmula de puntaje (RF-07)
```text
base = 1000
bonus_max = 500
elapsed = receivedAt - startsAt (en ms)
duration = endsAt - startsAt (en ms)
ratio = clamp(elapsed / duration, 0, 1)
bonus = round(bonus_max * (1 - ratio))
score = base + bonus si la respuesta es correcta
score = 0 si es incorrecta
```


## Fórmula de avatar (ADR-0009)

```text
h = fnv1a(nickname_resuelto)
shape = h % 4 // 4 formas disponibles
color = (h >> 8) % 8 // 8 colores de paleta
initial = upper(primer_caracter(nickname_resuelto))
```

## Desempate

Cuando dos o más alumnos terminan con el mismo `score`, el orden se resuelve
así (en orden, hasta desempatar):

1. **Menor `totalElapsedCorrect`** (suma de `elapsed` de respuestas correctas,
   en milisegundos). Menos tiempo = mejor.
2. **Más respuestas correctas** (`correctCount`). A igual tiempo total, quien
   acertó más veces.
3. **Menor `joinedAt`** (el que se unió primero).
4. **`nickname` en orden lexicográfico ascendente** (desempate determinista
   final).

`correctCount` y `totalElapsedCorrect` son campos del modelo de alumno en la
sala; no se envían al cliente en `leaderboard.update`, solo se usan para
ordenar.
