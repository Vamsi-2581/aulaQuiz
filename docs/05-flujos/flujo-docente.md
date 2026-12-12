# Flujo del docente

## Antes de clase

1. Abrí `/teacher` e ingresá la credencial de la instancia antes de compartir pantalla.
2. Al pulsar **Crear sala**, el panel envía `teacher.create`. Recibe el código,
   el estado inicial y un `teacherToken` de reconexión que guarda en `localStorage`.
3. Compartí únicamente el código de cuatro caracteres (por ejemplo, `AB23`)
   por el chat de Zoom. El panel muestra el contador de alumnos.

## Durante la partida

| Estado | Acción | Qué ve la clase |
|---|---|---|
| Lobby | **Iniciar** | Primera pregunta y tiempo restante |
| Pregunta abierta | **Cerrar pregunta** o esperar a que se agote el tiempo | Opción correcta, conteos y ranking |
| Resultados | Comentar por Zoom | Los resultados permanecen visibles |
| Resultados | **Siguiente** | Próxima pregunta o podio si era la última |
| Podio | **Cerrar sala** | Fin de la sesión |

El panel habilita **Siguiente** al recibir resultados. Si se corta la conexión,
el reloj del servidor sigue corriendo. El panel puede recuperar la sala con
`teacher.reconnect` mientras exista, incluso pasados 60 s. Reconstruye los
controles desde `room.snapshot`. Una conexión reemplazada deja de reintentar.

## Después de clase

Al cerrar, la sala se libera sin esperar a PostgreSQL. Se descartan los datos
individuales y los tokens de sala. El docente autenticado con la credencial de
instancia consulta el reporte agregado o recibe un aviso si falló el guardado.

El panel usa HTML, CSS y JavaScript nativos. Al compartir pantalla, mantener
visible el ranking agregado y ocultar las credenciales.
