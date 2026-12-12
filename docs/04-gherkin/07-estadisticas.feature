# language: es
Característica: Reporte agregado al cerrar la sala
  Antecedentes:
    Dado que el docente está autenticado en la instancia "default"
    Y la partida terminó con 2 participantes y una pregunta cuya opción correcta es "b"

  Escenario: El docente consulta el reporte después del cierre
    Dado que el primer participante cambió de "a" a "b" antes del cierre
    Y el segundo eligió "a"
    Cuando el docente cierra la sala y concluye el guardado
    Entonces el reporte muestra 2 participantes, 2 respuestas y 1 acierto
    Y muestra 1 respuesta por opción y el tiempo promedio de las respuestas finales
    Y no se guardan identidades, puntajes individuales ni respuestas individuales

  Escenario: Cierre repetido
    Cuando el servidor procesa dos veces el cierre de la misma partida
    Entonces queda una sola sesión con una fila para la pregunta

  Escenario: Fallo de almacenamiento
    Dado que PostgreSQL está inaccesible
    Cuando el docente cierra la sala
    Entonces la sala se libera sin esperar a PostgreSQL
    Y el podio ya mostrado no cambia
    Y al vencer el plazo el docente ve que el reporte no está disponible
    Y no queda un reporte parcial

  Escenario: El reporte pertenece a otro tenant
    Dado que solo existe el reporte solicitado en otro tenant de prueba
    Cuando el docente solicita ese reporte
    Entonces no recibe datos del otro tenant
