# language: es

Característica: Reconexión de alumnos y docente

  Antecedentes:
    Dado que existe la sala "AB23"
    Y la alumna "Ana (2)" tiene una sesión válida y 1240 puntos

  Escenario: La reconexión recupera incluso una opción cuyo ACK se perdió
    Dado que el servidor aceptó la opción "b" de "Ana (2)" y se perdió la confirmación
    Y el corte duró 30 segundos y la pregunta 3 sigue abierta
    Cuando la alumna reconecta con su sessionToken
    Entonces recibe "room.snapshot" con el mismo studentId, nickname, avatarSeed y puntaje
    Y recupera su opción "b" y el "endsAt" original sin reenviar la respuesta
    Y puede cambiar de opción hasta el cierre
    Y no se consume otra plaza ni se agrega otro sufijo

  Escenario: Reconexión en el lobby con la sala llena
    Dado que hay 200 plazas ocupadas, incluida la sesión de la alumna en gracia
    Cuando la alumna reconecta tras 59 segundos
    Entonces recibe "room.snapshot" con fase "lobby" y 200 participantes
    Y no recibe una lista de compañeros

  Escenario: La sesión del alumno vence a los 60 segundos
    Dado que pasaron 60 segundos desde que el servidor detectó la desconexión
    Cuando la alumna intenta recuperar su sesión
    Entonces recibe el error "session_expired" y deja de reintentar
    Y la plaza queda libre

  Escenario: Una pregunta se cierra durante un corte
    Dado que durante el corte venció la pregunta y el docente aún no avanzó
    Cuando la alumna recupera su sesión dentro de los 60 segundos
    Entonces recibe "question_closed" en el snapshot con los conteos y la opción correcta
    Y ve su última selección, puntaje y posición sin volver a responder

  Escenario: Reconexión durante el podio
    Dado que la sala está en fase "finished"
    Cuando la alumna reconecta tras 5 segundos
    Entonces el snapshot contiene el podio y su resultado final

  Escenario: El docente puede volver después de 60 segundos
    Dado que quedan 10 segundos de la pregunta 3
    Cuando el docente pierde la conexión
    Entonces los alumnos reciben "teacher.disconnected" sin plazo de gracia
    Cuando vence el tiempo de la pregunta
    Entonces se muestran resultados sin abrir la pregunta siguiente
    Cuando el docente reconecta a los 90 segundos con el teacherToken de la sala
    Entonces recibe "room.snapshot" en fase "question_closed" con los resultados
    Y los alumnos reciben "teacher.reconnected"
    Y el docente puede pulsar "Siguiente"

  Escenario: Se intenta recuperar una sala cerrada
    Dado que el docente cerró la sala
    Cuando se intenta reconectar con el teacherToken anterior
    Entonces se recibe "session_expired"

  Esquema del escenario: Una nueva conexión reemplaza la anterior
    Dado que hay una conexión activa de <rol>
    Cuando otra conexión presenta su <token> válido
    Entonces la nueva recibe "room.snapshot"
    Y el servidor intenta enviar "session.takeover" a la anterior y la cierra con código 4000
    Y la anterior deja de reintentar aunque solo reciba el cierre
    Y la anterior ya no puede modificar la sala

    Ejemplos:
      | rol     | token        |
      | alumno  | sessionToken |
      | docente | teacherToken |
