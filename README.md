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

Ya se puede ejecutar el servidor HTTP y probar el transporte WebSocket.
Las salas, el ingreso y las preguntas en vivo siguen en desarrollo.
El [contrato SQL](database/README.md) se prueba por separado.

### Probar el servidor localmente

Necesitás Go 1.26 o posterior. Desde la raíz del repositorio, en Bash con
OpenSSL, generá un token efímero para esta ejecución y usá el quiz de ejemplo.

```bash
go build -o aulaquiz ./cmd/aulaquiz
QUIZ_PATH=testdata/quiz.json TEACHER_TOKEN="$(openssl rand -hex 32)" ./aulaquiz
```

Abrí [la página de desarrollo](http://localhost:8080/) y seguí el enlace
**Comprobar estado**. También podés ejecutar `curl -fsS http://localhost:8080/healthz`
en otra terminal. Esperá `ok`. Detené el proceso con Ctrl+C.

- `PORT` acepta 1 a 65535 y usa 8080 por defecto. Escucha en todas las interfaces.
  Usá una red de desarrollo de confianza.
- `QUIZ_PATH` debe apuntar a un archivo legible con JSON válido. La validación
  del [formato de quiz](docs/02-arquitectura/formato-quiz.md) se sigue en
  [#28](https://github.com/dperalta86/aulaQuiz/issues/28).
- `TEACHER_TOKEN` es obligatorio. Guardalo fuera del repo. La autenticación
  se integrará al crear salas.
- `ALLOWED_ORIGIN` permite exigir el origen exacto de WebSocket, por ejemplo
  `http://localhost:8080`, sin barra final. Mantené el mismo host.
- El arranque funciona sin PostgreSQL ni herramientas de migración. El binario
  incluye los archivos públicos de `web/`. Recompilá después de editarlos.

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
