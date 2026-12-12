# language: es

Característica: Sala y registro de alumnos

  Antecedentes:
    Dado que el servidor está corriendo
    Y el docente tiene un quiz cargado con 10 preguntas

  Escenario: El docente crea una sala
    Cuando el docente envía "teacher.create" con la credencial de instancia válida
    Entonces recibe un código de 4 caracteres
    Y recibe en "teacher.created" un teacherToken distinto del secreto de instancia
    Y la sala queda en fase "lobby"

  Escenario: Un alumno se une con nickname
    Dado que existe la sala "AB23" en fase "lobby"
    Cuando un alumno se une con nickname "Ana" y sin email
    Entonces recibe un sessionToken
    Y recibe un avatarSeed derivado de "Ana"
    Y el docente ve el conteo actualizado sin una lista de nombres

  Escenario: Un alumno se une con email institucional opcional
    Dado que existe la sala "AB23" en fase "lobby"
    Cuando un alumno se une con nickname "Beto" y email "beto@frba.utn.edu.ar"
    Entonces el join es exitoso
    Y el email no se usa para ningún lookup

  Escenario: Nombres repetidos conservan identidades separadas
    Dado que existe la sala "AB23" con un alumno "Ana"
    Cuando otro alumno se une con nickname " ana "
    Entonces recibe "student.joined" con nickname "ana (2)"
    Y tiene un studentId diferente al de "Ana"
    Y su avatarSeed deriva de "ana (2)"
    Y el primer alumno sigue viendo su propio nombre "Ana"

  Escenario: El límite se aplica antes del sufijo
    Dado que existe la sala "AB23" con un alumno "abcdefghijklmnopqrst"
    Cuando otro alumno se une con nickname "abcdefghijklmnopqrst"
    Entonces recibe el nombre completo "abcdefghijklmnopqrst (2)"

  Escenario: Una sesión vencida no libera el sufijo
    Dado que ingresaron "Ana" y "Ana (2)" a partir del mismo apodo
    Y expiró la sesión de la segunda persona
    Cuando otra persona ingresa con "Ana"
    Entonces recibe "Ana (3)"

  Escenario: El lobby informa la cantidad sin exponer a otros alumnos
    Dado que existe la sala "AB23" con un alumno "Ana"
    Cuando otro alumno ingresa en "ab23" con nickname "Beto"
    Entonces ambos ven 2 participantes
    Y cada uno recibe solo su propia identidad, nombre y avatar
    Y ninguno recibe el correo, token ni respuestas del otro

  Escenario: Credencial de instancia inválida
    Cuando se intenta crear una sala con un accessToken inválido
    Entonces se recibe el error "not_teacher"
    Y no se crea una sala

  Escenario: Un alumno no puede controlar la partida
    Dado que un alumno ingresó en la sala "AB23"
    Cuando intenta enviar "teacher.start" por su conexión
    Entonces recibe "not_teacher" y la sala continúa en el lobby

  Escenario: Ya hay una sala activa
    Dado que existe la sala "AB23"
    Cuando el docente intenta crear una segunda sala con una credencial válida
    Entonces recibe el error "room_active"
    Y la sala original sigue activa

  Escenario: Nickname vacío es rechazado
    Dado que existe la sala "AB23"
    Cuando un alumno intenta unirse con nickname ""
    Entonces recibe error "nickname_invalid"

  Escenario: Código de sala inexistente
    Cuando un alumno intenta unirse a la sala "ZZZZ"
    Entonces recibe error "room_not_found"

  Escenario: Cierre de sala descarta los datos
    Dado que existe la sala "AB23" con alumnos conectados
    Cuando el docente cierra la sala
    Entonces todos los clientes conectados reciben "room.closed" y dejan de reconectar
    Y el estado de la sala se descarta de la memoria
