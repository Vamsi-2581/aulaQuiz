# ADR-0016 — Control de preguntas y recuperación de la sala

- **Estado:** aceptado
- **Fecha:** 2026-12-12
- **Referencias:** #6, #13, #18, #19, #21, #25, #39. Complementa ADR-0002, ADR-0006, ADR-0007, ADR-0011, ADR-0013 y ADR-0014.

## Contexto

El docente necesita comentar los resultados por Zoom antes de continuar.
El cierre manual puede coincidir con el vencimiento o una reconexión. Los
clientes deben recuperar la misma fase sin repetir respuestas ni divulgar
los datos de otros alumnos.

## Decisión

1. En `question_open`, **Cerrar pregunta** envía `teacher.closeQuestion`.
   El reloj del servidor también puede cerrar la pregunta. La primera causa
   efectiva fija los resultados una sola vez y deja la sala en `question_closed`.
2. En `question_closed`, **Siguiente** envía `teacher.advance`. Abre la
   próxima pregunta o muestra el podio si era la última. Ambos comandos
   identifican la pregunta para impedir que un envío atrasado afecte a otra.
   La pérdida del docente no detiene el reloj ni hace avanzar la sala.
3. La sesión del alumno tiene 60 s de gracia. La del docente dura hasta
   cerrar la sala. El servidor autentica `teacher.create` como primer mensaje
   de aplicación mediante el secreto de instancia. Devuelve un token distinto
   limitado a esa sala para `teacher.reconnect`. No incluir secretos en URL,
   registros, snapshots ni mensajes colectivos.
4. El servidor confirma la creación y el ingreso con una vista inicial.
   Al reconectar, envía `room.snapshot` según fase y rol, con la última
   selección válida solo para su autor. El lobby muestra el conteo agregado.
   Enviar `room.closed` antes de liberar las conexiones sin esperar a la base.

## Justificación

Separar cierre y avance conserva el tiempo de explicación. Comprobar fase
e identificador evita procesar dos veces un mismo comando. Reconstruir la
vista desde el servidor evita depender de eventos perdidos durante un corte.

## Consecuencias

- Los clientes muestran acciones según la fase confirmada por el servidor.
- La aplicación debe probar cierre simultáneo, comandos atrasados, reconexión
  en cada fase y separación de datos entre clientes con WebSockets de prueba.
- El [protocolo](../02-arquitectura/protocolo-websocket.md) define los campos.
  Se mantiene un único transporte en tiempo real y una sala activa por instancia.

## Alternativas consideradas

- Avanzar al vencer el tiempo impide que el docente elija cuánto comentar.
- Cerrar y avanzar con la misma acción permite saltar los resultados por error.
- Una lista individual en el lobby revela información ajena al conteo requerido.
