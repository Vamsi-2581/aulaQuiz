# Criterios de integración de ChameleonDB

El [ADR-0014](../03-adr/ADR-0014-postgresql-chameleondb.md) define el uso de
la CLI durante el diseño del esquema. El [contrato PostgreSQL](../../database/README.md)
es la referencia para revisar cualquier migración. Para contribuir a aulaQuiz
alcanza con ese contrato y sus pruebas públicas.

## Criterios para aceptar una migración

- Revisar el SQL completo y los cambios sobre datos existentes.
- Verificar la integridad de las estadísticas, el aislamiento por tenant
  y la actualización de una instalación anterior en una base descartable.
- Documentar en la migración cualquier ajuste manual y su condición de retiro.
- Mantener la CLI fuera del servidor, sin acceso a credenciales reales.

El [ADR-0015](../03-adr/ADR-0015-independencia-de-proyectos.md) establece la
independencia entre proyectos. Las evaluaciones de la herramienta y sus
informes se mantienen fuera del repositorio público. Los cambios que adopte
aulaQuiz deben poder revisarse sin acceso a ese material.
