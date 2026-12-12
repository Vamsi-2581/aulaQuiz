# Contrato PostgreSQL de aulaQuiz

[ADR-0014](../docs/03-adr/ADR-0014-postgresql-chameleondb.md) establece el
motor de estadísticas. [schema.expected.sql](schema.expected.sql) define
el resultado que debe cumplir una instalación vacía. Es una referencia para
evaluar cualquier futura migración.
El despliegue usará migraciones versionadas y revisadas por separado.

## Verificación reproducible

Desde la raíz del proyecto, con Docker y la imagen oficial `postgres:16`:

```sh
sh database/test.sh
```

El script inicia PostgreSQL en un contenedor descartable sin red y sin montar
archivos del equipo. Lee el contrato y [las pruebas](schema.test.sql) por la
entrada estándar. No usa la conexión de la aplicación. La sesión de prueba
revierte sus datos sintéticos y el contenedor se elimina al salir. Un error
SQL inesperado o una operación inválida aceptada hacen fallar el comando.

La corrida del 12 de diciembre de 2026 pasó en PostgreSQL 16.15. Cubrió
sesiones válidas, una pregunta sin respuestas, dos tenants ficticios, claves
foráneas cruzadas, duplicados, tiempos, conteos y borrado en cascada.
Para comparar una generación futura, aplicar ese SQL en otra base vacía y
ejecutar las mismas pruebas. Revisar también las columnas y restricciones
del esquema resultante. El éxito de estas pruebas no garantiza por sí solo
la equivalencia completa.

## Qué identifica cada fila

- El operador crea el tenant `default` en la base exclusiva de cada instancia.
  El servidor obtiene el tenant del contexto en todas las operaciones.
- El UUID interno de un quiz representa un archivo inmutable. `file_hash` es
  SHA-256 de los bytes del archivo, en hexadecimal minúsculo. Se reutiliza
  la fila si coincide el hash dentro del tenant. Hasta un cambio de espacios
  genera otra revisión. `version` es la versión del [formato JSON](../docs/02-arquitectura/formato-quiz.md),
  actualmente 1. El ID textual del archivo no se convierte en UUID.
- Cada partida tiene un UUID estable que el servidor conserva al reintentar
  un cierre. Las preguntas se numeran desde cero en el orden del archivo.
  Cada opción figura una vez en la distribución, incluso si obtuvo cero votos.

## Responsabilidades al implementar StatsRepository

1. Obtener una copia de los agregados finales y liberar la sala antes de
   hacer E/S. No conservar datos de alumnos. Solo cuenta la última respuesta
   aceptada por alumno y pregunta.
2. Validar contra el quiz en memoria las claves de opción, el conteo de la
   opción correcta, la duración de cada pregunta y que las respuestas no
   excedan los participantes. SQL comprueba la estructura y la suma de la
   distribución, pero no tiene el contenido del cuestionario.
3. Dentro de una transacción, resolver la revisión del quiz, insertar la partida
   y guardar todas sus preguntas. Si la misma partida ya se confirmó, devolver
   el resultado existente sin volver a insertar preguntas. Una clave primaria
   impide duplicados, pero el adaptador debe manejar el conflicto y distinguir
   un reintento de un cierre inconsistente.
4. Exponer solo reportes confirmados al docente autenticado. Filtrar por
   tenant y sesión. Las claves compuestas evitan referencias entre tenants,
   pero no sustituyen el filtro de lectura ni el aislamiento por instancia.

Quedan para la integración las pruebas de reintento concurrente, fallos de
conexión, autorización del reporte, actualización y restauración.
