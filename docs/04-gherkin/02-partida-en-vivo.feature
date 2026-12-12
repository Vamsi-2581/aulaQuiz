# language: es

Característica: Partida en vivo

  Antecedentes:
    Dado que existe la sala "AB23" con 200 alumnos conectados
    Y el docente está conectado en el panel

  Escenario: El docente inicia la partida
    Cuando el docente inicia la partida
    Entonces todos los alumnos reciben "question.show" con la pregunta 1
    Y la sala pasa a fase "question_open"
    Y el mensaje incluye los timestamps "startsAt" y "endsAt"

  Escenario: Un alumno responde dentro de la ventana
    Dado que la pregunta 1 está abierta
    Cuando el alumno "Ana" selecciona la opción "b"
    Entonces recibe "answer.ack" con "accepted: true"
    Y su respuesta se registra con el timestamp del servidor

  Escenario: Un alumno responde fuera de la ventana
    Dado que la pregunta 1 se cerró
    Cuando el alumno "Ana" intenta seleccionar la opción "b"
    Entonces el alumno recibe "answer.ack" con "accepted: false" y "reason: question_closed"

  Escenario: El servidor cierra la pregunta y emite resultados
    Dado que la pregunta 1 está abierta con respuestas registradas
    Cuando el docente pulsa "Cerrar pregunta"
    Entonces todos los alumnos reciben "question.results"
    Y el mensaje incluye el conteo agregado por opción
    Y el mensaje incluye la opción correcta
    Y el mensaje incluye el top 5 del ranking
    Y la sala espera en "question_closed" sin abrir la siguiente pregunta
    Cuando el docente pulsa "Siguiente"
    Entonces se emite "question.show" para la pregunta 2

  Escenario: El docente no ocupa una de las 200 plazas
    Cuando intenta ingresar el alumno número 201 con un código y apodo válidos
    Entonces recibe el error "room_full"
    Y se conservan los 200 alumnos y el docente en la sala

  Escenario: La última respuesta válida reemplaza a la anterior
    Dado que la pregunta abierta tiene solo las opciones "a" y "b"
    Cuando un único alumno elige "a" y luego "b" a los 5 segundos
    Y después intenta responder "c" antes del cierre
    Entonces recibe dos confirmaciones positivas y un rechazo "invalid_option"
    Cuando vence el tiempo
    Entonces "question.results" cuenta 0 para "a" y 1 para "b"
    Y se puntúa una sola vez con el tiempo de la opción "b"
    Y se permanece en resultados hasta que el docente avance

  Escenario: El límite superior de tiempo es exclusivo
    Dado que el cliente muestra tiempo restante por un desfase de reloj
    Cuando el servidor recibe una respuesta exactamente en "endsAt"
    Entonces el alumno recibe "answer.ack" con "accepted: false" y "reason: question_closed"

  Escenario: Coinciden el cierre manual y el vencimiento
    Dado que está abierta la pregunta 1
    Cuando coinciden "teacher.closeQuestion" para esa pregunta y el vencimiento
    Entonces cada conexión recibe exactamente un "question.results"
    Y el puntaje se consolida una sola vez
    Y la sala queda en "question_closed"

  Escenario: Un comando atrasado no afecta a otra pregunta
    Dado que la pregunta 2 está abierta
    Cuando se recibe "teacher.closeQuestion" para la pregunta 1
    Entonces el docente recibe "invalid_state"
    Y la pregunta 2 continúa abierta

  Escenario: Siguiente no puede saltar la revisión de resultados
    Dado que la pregunta 1 sigue abierta
    Cuando el docente envía "teacher.advance" para esa pregunta
    Entonces recibe "invalid_state"
    Y la pregunta 1 continúa abierta

  Escenario: Actualización de ranking acotada
    Dado que la pregunta 1 está abierta
    Y llegan 50 respuestas en 2 segundos
    Entonces el servidor emite "leaderboard.update" como máximo 4 veces en esos 2 segundos

  Escenario: El servidor no retransmite respuestas individuales
    Dado que la pregunta 1 está abierta
    Cuando el alumno "Ana" responde "b"
    Entonces ningún otro alumno recibe un mensaje con la respuesta de "Ana"
