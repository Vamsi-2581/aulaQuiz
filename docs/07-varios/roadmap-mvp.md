# Roadmap MVP

Las fases agrupan los [hitos de GitHub](https://github.com/dperalta86/aulaQuiz/milestones).
Se puede trabajar en paralelo. Las etapas de aislamiento del modelo de tenant
describen versiones de producto y no numeran estos hitos.

## Fase 0 — Fundaciones

- [x] Alcance, requisitos, arquitectura, ADR, Gherkin y plan de carga.
- [x] Convenciones de contribución y política de privacidad.
- [ ] Completar CI de Go, crear el módulo y el servidor HTTP con `/ws`.
- [ ] Implementar los mensajes de `internal/protocol` y probar el contrato con `httptest`.

## Fase 1 — Sala, lobby y partida (v1)

- [ ] `internal/auth` con `Authenticator` y `StaticToken` para el docente.
- [ ] `internal/hub` con una sola sala activa y `internal/room` con fases de partida.
- [ ] `internal/client` con lectura, escritura, ping/pong y reemplazo de sesión.
- [ ] Registro efímero, nombres resueltos, avatares y reconexión.
- [ ] Puntaje, ranking y podio con pruebas unitarias de `internal/domain`.
- [ ] Cierre manual o por tiempo y avance explícito. Probar ráfagas de 200 alumnos antes de integrar la base.

## Fase 2 — Cliente (alumno y docente)

- [ ] `web/play.html` y `web/play.js` con ingreso, lobby, avatar, preguntas y resultados.
- [ ] `web/teacher.html` y `web/teacher.js` con creación, contador e inicio de partida.
- [ ] Separar **Cerrar pregunta**, **Siguiente** y **Cerrar sala**.
- [ ] Barra de tiempo, selección, feedback y podio accesibles con CSS.
- [ ] Reconexión con backoff, `room.snapshot` y manejo de `session.takeover`.

## Fase 3 — Markdown y validación de quizzes

- [ ] `internal/markdown` con parser, validación y pruebas de AST (ADR-0010).
- [ ] `internal/quiz` valida al arrancar el archivo indicado por `QUIZ_PATH`.
- [ ] `web/render-ast.js` compartido por ambos paneles.

## Fase 4 — Estadísticas en PostgreSQL (ADR-0014)

- [x] Aceptar ADR-0014 y definir el [esquema objetivo](../../database/schema.expected.sql).
- [ ] Elegir el driver PostgreSQL mediante ADR.
- [ ] Verificar instalación, actualización y restauración contra el [contrato SQL](../../database/README.md).
- [ ] Definir `StatsRepository` en el dominio e implementar `internal/storage/postgres` con pruebas de aislamiento.
- [ ] Reporte docente autenticado y prueba de cierre con PostgreSQL caído.

## Fase 5 — Hardening y calidad

- [ ] Verificar los escenarios Gherkin con pruebas de integración.
- [ ] Ejecutar los cinco escenarios de carga en k6, incluida la red degradada.
- [ ] Comprobar presupuesto de assets, peticiones externas y seguridad del renderer.
- [ ] Validar despliegue alojado e instalación propia, costos y estabilidad.

## Piloto y publicación

- [ ] Clase con 200 alumnos por Zoom.
- [ ] Recolección de métricas agregadas, feedback y ajustes posteriores.

- [x] Licencia MIT
- [ ] README final con instrucciones de uso
- [ ] Anuncio a la comunidad docente de la facultad

## Modo presencial (post-MVP)

- [ ] Adaptar a red local (Raspberry Pi o servidor en el aula)
- [ ] Test de carga en Wi-Fi de aula
- [ ] Consideraciones de NAT y contención de espectro

## Otras propuestas posteriores al MVP

- [ ] Evaluar visor histórico de partidas y editor visual de quizzes.

- [ ] Comando `aulaquiz report --quiz <id> --last <n>` que lee PostgreSQL y
      muestra promedios por pregunta
- [ ] Multi-quiz: `QUIZ_DIR` en vez de `QUIZ_PATH`, selector en el panel
- [ ] Evaluar donaciones voluntarias para cubrir infraestructura

## Multi-tenant (futuro)

Ver `docs/02-arquitectura/modelo-tenant.md` para la estrategia completa.

- [ ] OAuth para docentes (recomendado: `goth`)
- [ ] ADR de aislamiento en PostgreSQL antes de compartir instancias
- [ ] Selector de quiz filtrado por tenant
- [ ] Panel de reportes filtrado por tenant
- [ ] Migración de datos existentes (`default` → tenant real)
