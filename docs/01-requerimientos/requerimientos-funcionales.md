# Requerimientos funcionales

## RF-01 — Crear sala (docente)

El docente acredita el acceso con el secreto de instancia y crea la única
sala activa. Recibe un código de cuatro caracteres y un token de reconexión
exclusivo de la sala. Solo comparte el código por Zoom.

## RF-02 — Unirse a sala (alumno)

El alumno ingresa el código y se registra con:
- **Nickname** (obligatorio, 1–20 caracteres). El servidor lo usa como
  **display name**; en caso de colisión (case-insensitive) agrega un
  sufijo determinístico `" (N)"` para desambiguar el leaderboard.
- **Email institucional** (opcional, no se valida).

El registro es **efímero**: los datos viven solo mientras la sala existe y se
descartan al cerrarse. La identidad interna del alumno es un `studentId`
opaco, generado por el servidor; el nickname nunca se usa como clave.
No hay cuentas. En el lobby se muestran la cantidad de plazas ocupadas y los
datos propios. El sufijo no cuenta para el límite de entrada y no se reutiliza
al expirar una sesión (ADR-0013).

## RF-03 — Avatar generado

Cada alumno recibe un avatar **generado localmente** a partir de un hash de su
nickname resuelto: combinación determinística de forma + color + inicial. No hay subida
de imágenes ni requests a servicios externos.

## RF-04 — Iniciar partida

El docente, desde su panel, inicia la partida. Todos los alumnos conectados
reciben el evento y pasan a la primera pregunta.

## RF-05 — Pregunta en vivo

Para cada pregunta:
- El servidor emite el AST del enunciado y las opciones, `startsAt` y `endsAt`.
- El cliente calcula el tiempo restante localmente para animar la barra.
- El alumno selecciona una opción y puede cambiarla hasta que el servidor marque
  el cierre.
- El servidor contabiliza solo la última respuesta válida recibida antes del cierre manual
  o de `endsAt`, lo que ocurra primero. Una opción inválida no reemplaza la anterior.

## RF-06 — Resultados por pregunta

Al vencer el tiempo o pulsar **Cerrar pregunta**, el servidor emite una sola vez
el conteo agregado por opción, la opción correcta y el top 5 del ranking. El cliente muestra el resultado y el
puntaje propio. La pregunta permanece cerrada hasta que el docente pulsa
**Siguiente**. Entonces empieza otra pregunta o se muestra el podio (ADR-0016).

## RF-07 — Puntaje

El puntaje por respuesta correcta se calcula en el servidor:
`base + bonus_velocidad`, donde `bonus_velocidad` decrece linealmente desde el
inicio hasta el vencimiento previsto. Cerrar antes no reescala el bonus. Respuesta incorrecta: 0 puntos.
Ver `docs/07-varios/glosario.md` para la fórmula exacta.

## RF-08 — Ranking en vivo

El cliente muestra el top 5 y la posición propia. Durante la pregunta transcurren al menos 500 ms entre actualizaciones del ranking. El cierre publica el resultado consolidado (ADR-0007).

## RF-09 — Fin de partida y podio

Al pulsar **Siguiente** en los resultados de la última pregunta, el servidor emite el podio (top 3) y la
posición final de cada alumno. El cliente muestra animación de podio.

## RF-10 — Reconexión

Si un alumno pierde la conexión, al reconectar con su token de sesión recupera
su estado (nombre resuelto, avatar, puntaje, opción aceptada y fase vigente) sin perder progreso.
El servidor mantiene la sesión viva **60 segundos** tras la desconexión.

## RF-11 — Cierre de sala

El docente cierra la sala. Todos los clientes reciben el evento, se muestra un
mensaje final y se descarta el estado individual. El cierre no espera al guardado del reporte.

## RF-12 — Markdown en preguntas y opciones

Las preguntas y opciones admiten un subconjunto de Markdown (ADR-0010).
El servidor parsea a AST al cargar el quiz; el cliente renderiza el AST
construyendo nodos DOM. El string Markdown original no se envía al cliente.

## RF-13 — Validación del quiz al arrancar

Si el archivo de quiz tiene errores de estructura o de sintaxis Markdown, el
servidor no arranca y emite un mensaje claro con la ubicación del error
(`formato-quiz.md`).

## RF-14 — Límite de sala

La sala admite hasta **200 alumnos** más el docente. Un join número 201
recibe `error { code: "room_full" }`.

## RF-15 — Takeover de sesión

Una nueva conexión con un `sessionToken` de alumno o `teacherToken` de docente
válido toma el control (ADR-0011). El servidor intenta notificar a la anterior
con `session.takeover` y la cierra con código 4000. Cualquiera de esas señales
detiene sus reintentos y muestra un aviso.

## RF-16 — Docente desconectado

Si el docente pierde la conexión durante una partida, el juego **no se pausa**.
Los alumnos reciben `teacher.disconnected`. Al reconectar, el docente recibe
`room.snapshot` con el estado vigente y puede continuar. Los alumnos reciben
`teacher.reconnected`. El token docente sigue vigente hasta cerrar la sala,
incluso pasados 60 s. Si vence la pregunta, la sala espera en resultados.

## RF-17 — Reporte post-partida

El docente autenticado puede consultar los participantes totales y, por
pregunta, los aciertos, la distribución por opción y el tiempo medio de las
respuestas finales aceptadas. Si falla el guardado, el panel indica que el
reporte no está disponible. El cierre repetido no duplica resultados.
