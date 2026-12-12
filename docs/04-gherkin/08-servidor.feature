# language: es

Característica: Arranque y cierre del servidor base

  Escenario: Comprobar el servidor sin servicios externos
    Dado un token docente configurado y un archivo de quiz con JSON válido
    Y no hay PostgreSQL ni herramientas de migración
    Cuando arranca el servidor sin configurar PORT
    Entonces en el puerto 8080 se puede abrir la página de desarrollo
    Y GET /healthz devuelve HTTP 200 con el texto "ok"
    Y los archivos de configuración y el quiz quedan fuera de los recursos públicos

  Escenario: Configuración incompleta
    Dado que falta TEACHER_TOKEN
    Cuando se intenta iniciar el servidor
    Entonces el proceso termina con error antes de escuchar conexiones
    Y el mensaje identifica la variable sin revelar credenciales

  Esquema del escenario: Apagado con clientes conectados
    Dado que hay conexiones WebSocket abiertas en /ws
    Cuando el servidor recibe <señal>
    Entonces deja de aceptar conexiones y envía el cierre 1001
    Y espera hasta cinco segundos en total antes de terminar

    Ejemplos:
      | señal   |
      | SIGINT  |
      | SIGTERM |
