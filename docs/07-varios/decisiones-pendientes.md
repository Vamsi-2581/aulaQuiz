# Decisiones pendientes

Archivo vivo. Cada ítem se resuelve con un ADR, se mueve al doc correspondiente
y se borra de acá. Si un agente va a implementar algo en esta lista, **primero**
propone resolución y abre ADR.

## Abiertas

| # | Tema | Estado |
|---|---|---|
| 1 | Modo presencial (v2) | fuera de alcance v1 |
| 2 | Editor visual de quizzes (v2) | fuera de alcance v1 |
| 3 | Visor histórico de partidas desde el cliente (v2) | fuera de alcance v1 |
| 4 | Listas y tablas en Markdown (v2) | fuera de alcance v1 |
| 5 | Anidamiento en Markdown (v2) | fuera de alcance v1 |
| 6 | i18n (v2) | fuera de alcance v1 |
| 7 | Soporte de imágenes en preguntas (v2) | fuera de alcance v1 |
| 8 | Multi-tenant en operación (post-MVP) | ver `modelo-tenant.md` |
| 9 | OAuth para docentes (post-MVP) | ver `modelo-tenant.md` |
| 10 | Modelo freemium / monetización (post-MVP) | no decidido |
| 11 | Aislamiento entre tenants en PostgreSQL | decisión posterior al MVP |

## Resueltas (referencia)

| Tema | Resolución |
|---|---|
| Respuestas de `student.join` / `teacher.create` | `student.joined` / `teacher.created` con snapshot + token (protocolo de v1) |
| Control docente | Cierre manual o por tiempo, luego avance explícito (ADR-0016) |
| Formato del quiz | `docs/02-arquitectura/formato-quiz.md` |
| Tie-break de puntajes | Glosario, sección "Desempate" |
| Takeover de sesión | ADR-0011 |
| Markdown en preguntas y opciones | ADR-0010 |
| Límite de alumnos | 200 alumnos más el docente. Alumno 201 recibe `room_full` (RF-14) |
| Docente desconectado | El reloj continúa y el docente puede volver hasta el cierre de sala |
| Formato del nickname | ADR-0013, apodo resuelto con sufijo y `studentId` opaco |
| Quiz inválido al arrancar | `formato-quiz.md`, validación bloqueante |
| Multi-tenant | Estrategia documentada en `modelo-tenant.md`; esquema preparado desde Fase 1 |
| Persistencia de estadísticas | PostgreSQL y ChameleonDB para el diseño del esquema (ADR-0014) |
| Datos de alumnos persistidos | Ninguno (ADR-0005 + ADR-0014) |
