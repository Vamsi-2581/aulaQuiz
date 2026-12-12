# aulaquiz

Alternativa autoalojable y libre a herramientas de quiz en vivo (tipo Wayground/Quizizz)
pensada específicamente para el escenario **clase online con 200 alumnos conectados
simultáneamente por Zoom**.

![first-banner image](img/banner.jpg)

## Reglas y seguridad

Antes de proponer cambios, revisá [las reglas del proyecto](AGENTS.md).
Para comunicar una vulnerabilidad usá el [canal privado](SECURITY.md).

## Principios de diseño

1. **El cliente es el recurso escaso.** Zoom ya consume ~1–1.5 GB de RAM en el alumno.
   Nuestro cliente debe ser casi invisible: vanilla JS, CSS nativo, sin frameworks.
2. **El servidor es la única fuente de verdad.** Temporizador, validez de respuestas,
   puntaje y ranking se deciden en el backend.
3. **Diseñado para la red imperfecta.** Reconexión con snapshot de estado y período
   de gracia. La conexión *se va* a caer; el sistema debe sobrevivir a eso.
4. **Partida en memoria.** El juego debe continuar aunque falle el guardado
   del reporte.

## Cómo se va a usar

La opción principal prevista es una instancia gratuita alojada para el docente.
Una institución o un docente técnico también podrá [operar su propia instancia](docs/02-arquitectura/despliegue.md).
En v1 cada instancia admite un docente y una sala activa.

## Stack

- **Backend:** Go + `github.com/coder/websocket`, binario único con assets embebidos (`embed`).
- **Frontend:** HTML + CSS + JavaScript vanilla. Sin build step.
- **Transporte:** WebSocket sobre el mismo host del servidor.
- **Persistencia prevista:** PostgreSQL para estadísticas agregadas.
  Elegimos [ChameleonDB](https://chameleondb.dev/) para gestionar el esquema.
  Ver [ADR-0014](docs/03-adr/ADR-0014-postgresql-chameleondb.md) y
  [contrato PostgreSQL](database/README.md).

## Documentación

Toda la documentación vive en [`docs/`](./docs). Empezá por:

- [`docs/01-requerimientos/alcance.md`](./docs/01-requerimientos/alcance.md)
- [`docs/02-arquitectura/vision-general.md`](./docs/02-arquitectura/vision-general.md)
- [`docs/03-adr/`](./docs/03-adr) — decisiones y su justificación
- [`docs/07-varios/roadmap-mvp.md`](./docs/07-varios/roadmap-mvp.md)

## Estado

El MVP está en diseño. Todavía no hay un servidor Go ni un cliente para ejecutar.
Podés revisar las especificaciones o [probar el contrato SQL](database/README.md).

## Cómo colaborar

En el [tablero del MVP](https://github.com/users/dperalta86/projects/2), buscá
**Ready** para ver tareas disponibles. Cada issue indica el hito, qué entregar y
cómo comprobarlo. Para empezar sin instalar Go podés trabajar en ejemplos de
puntaje, escenarios de reconexión o accesibilidad del ingreso.

Consultá la [guía de contribución](CONTRIBUTING.md) y los
[issues para empezar](https://github.com/dperalta86/aulaQuiz/issues?q=is%3Aissue+is%3Aopen+label%3A%22good+first+issue%22).
Comentá en el issue para coordinar y abrí una PR en borrador desde tu fork.
No necesitás permisos de escritura. Para pedir ayuda, contá qué probaste y
dónde te trabaste, siempre con datos ficticios.

## Licencia

[LICENCIA](LICENSE)
