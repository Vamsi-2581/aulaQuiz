# ADR-0015 — Independencia de proyectos y uso de herramientas externas

- **Estado:** aceptado
- **Fecha:** 2026-12-12
- **Relacionado:** [ADR-0014](ADR-0014-postgresql-chameleondb.md), en revisión independiente.

## Contexto

aulaQuiz comparte desarrolladores con ChameleonDB. Conocer detalles internos
podría ocultar dificultades que encontraría cualquier otro consumidor al
instalar, configurar o actualizar la herramienta. También podría llevarnos
a cambiar el modelo de aulaQuiz para acomodar una limitación transitoria.

## Decisión

Desde aulaQuiz tratamos ChameleonDB y las demás herramientas externas como
productos independientes. Cada proyecto conserva sus decisiones técnicas,
prioridades, versiones y tiempos de entrega. Esta política rige desde la
evaluación y no autoriza por sí sola incorporar dependencias.

Usamos documentación oficial, interfaces públicas, versiones publicadas,
notas de versión e issues públicos. Desde aulaQuiz queda prohibido inspeccionar
el código de la otra herramienta, incluso si es público, consultar material
privado, modificar su repositorio o trabajar contra ramas o compilaciones
sin publicar. Esto también se aplica a agentes y automatizaciones.

Primero definimos el resultado esperado en aulaQuiz y una prueba observable.
Después evaluamos la herramienta con una versión publicada identificada
explícitamente y datos sintéticos. La prioridad de cada caso expresa su
impacto en aulaQuiz. El otro proyecto decide cómo y cuándo atenderlo.

### Cómo actuar ante una limitación

| Situación | Acción desde aulaQuiz |
|---|---|
| La función está disponible | Usarla mediante su interfaz pública y conservar la prueba. |
| La documentación es insuficiente | Reportar qué paso resultó ambiguo y qué ejemplo permitiría completarlo. |
| Hay un error reproducible | Buscar duplicados y reportar el caso mínimo con la versión afectada. |
| Falta una capacidad | Solicitarla describiendo el caso de uso, el impacto y el resultado esperado. |
| Esperar una solución bloquearía el avance | Implementar una alternativa local compatible con los ADR vigentes y registrar cómo retirarla. Continuar el trabajo independiente. |
| Se publica otra versión | Probar el caso original y las regresiones con esa versión antes de adoptarla. |
| Se confirma la solución | Retirar la alternativa en un cambio revisable, conservar la prueba y actualizar la compatibilidad. |
| Hay información sensible o privada | Usar un informe privado en Markdown. Esta regla tiene prioridad sobre la publicación de un issue. |

### Comunicación entre proyectos

Para un caso público, revisar primero los issues existentes. Enlazar el
correspondiente o abrir uno por el canal oficial con versión, pasos mínimos,
entrada sintética, resultado esperado, resultado observado e impacto.
Distinguir una necesidad de aulaQuiz de una garantía documentada por la
herramienta. Evitar prescribir cambios internos.

Si el caso no se puede publicar, preparar un informe autónomo en
`.dev/integrations/<herramienta>/feedback/`. Compartir solo el informe revisado
por el canal autorizado, sin dar acceso al otro proyecto. Excluir credenciales
y datos de alumnos de ambos canales. Respetar la política de divulgación del
proveedor para problemas de seguridad.

### Alternativas temporales

Registrar en aulaQuiz la versión afectada, el caso de prueba, la decisión
local, los riesgos, el enlace al issue si existe y una condición verificable
de retiro. Documentar junto al cambio público lo necesario para mantenerlo
sin depender de archivos privados. Una alternativa que cambie la arquitectura
o añada una dependencia requiere su propio ADR.

Por ejemplo, si el generador omite una restricción necesaria, conservar el
requisito de integridad. En el laboratorio se puede evaluar SQL complementario.
Para retirarlo hay que comprobar que el esquema generado rechaza los mismos
datos inválidos, tanto en una instalación limpia como al actualizar.

## Justificación

La prueba desde la perspectiva del consumidor permite detectar problemas de
instalación, documentación y compatibilidad. Un caso reproducible permite a
ambos proyectos verificar el resultado sin compartir sus implementaciones.

## Consecuencias

- aulaQuiz puede avanzar sin depender de una fecha de entrega externa.
- El equipo mantiene pruebas y alternativas locales mientras hagan falta.
- Una corrección anunciada o un issue cerrado no bastan para retirar una
  alternativa. Hace falta verificar la versión publicada.

## Alternativas consideradas

- **Desarrollo coordinado contra ramas privadas.** Dificulta que terceros
  reproduzcan el entorno y acopla los calendarios de publicación.
- **Esperar siempre la próxima versión.** Bloquea tareas que podrían avanzar
  con una solución local compatible con las restricciones del proyecto.
