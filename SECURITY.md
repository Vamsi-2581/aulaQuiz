# Política de seguridad

## Alcance

La partida vive en memoria y el registro del alumno es efímero. Los reportes
solo deben conservar estadísticas agregadas. Cualquier exposición de datos
individuales, tokens o reportes de otra instancia merece una revisión privada.

Las superficies de ataque incluyen los siguientes casos.

- Inyección en el cliente (XSS) vía nickname o textos de pregunta.
- Denegación de servicio (saturación de WebSockets, mensajes gigantes).
- Fuga de estado entre salas.
- Manipulación del protocolo para alterar puntajes o ranking.

## Cómo reportar

**No abras un issue público para reportar una vulnerabilidad.**

Abrí un [reporte privado de seguridad](https://github.com/dperalta86/aulaQuiz/security/advisories/new).
Usá datos ficticios y excluí credenciales, tokens y datos de alumnos. Incluí lo siguiente.

- Descripción del problema.
- Pasos para reproducirlo.
- Impacto estimado.
- Versión/commit afectado.
- Si querés, una propuesta de mitigación.

## Qué esperar

- Acuse de recibo en un plazo razonable (esto es un proyecto a pulmón; sé paciente).
- Evaluación y, si aplica, fix.
- Crédito en el commit o en el release notes, si querés.
- No habrá recompensa económica (no hay presupuesto).

## Divulgación

Pedimos que no divulgues públicamente el problema hasta que exista un fix
disponible o hayan pasado 90 días desde el reporte, lo que ocurra primero.
