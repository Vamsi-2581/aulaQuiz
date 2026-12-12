# ADR-0014 — PostgreSQL para estadísticas y ChameleonDB para gestionar el esquema

- **Estado:** aceptado
- **Fecha:** 2026-12-12
- **Seguimiento:** [#31](https://github.com/dperalta86/aulaQuiz/issues/31) y [#32](https://github.com/dperalta86/aulaQuiz/issues/32), abiertos originalmente para SQLite.
- **Supersede:** [ADR-0012](ADR-0012-persistencia-estadisticas-sqlite.md). Conserva ADR-0004 para la partida y ADR-0005 para la privacidad.

## Contexto

Queremos que un docente pueda usar aulaQuiz desde el navegador sin administrar
infraestructura. El proyecto podrá operar una instancia gratuita y una institución
podrá desplegar el mismo software por su cuenta. En ambos casos v1 tiene un solo
docente por instancia, una sala y hasta 200 alumnos. El piloto alojado requiere
asignar la instancia y el token al docente. El registro público queda fuera de v1.

La carga que importa durante la clase es la ráfaga de respuestas. Para diez
preguntas, el cierre guarda una sesión y diez filas de resultados, independientemente
de cuántas veces haya cambiado de opción cada alumno.

## Decisión

1. Mantener en un único proceso Go el reloj, las respuestas, el ranking y la
   reconexión. El juego funciona aunque PostgreSQL esté caído, incluso al iniciar.
2. Usar PostgreSQL como único motor de estadísticas. El adaptador
   `internal/storage/postgres` implementa `StatsRepository` con `database/sql`.
   La elección del driver requiere un ADR antes de incorporar la dependencia.
3. Al cerrar, obtener una copia de los agregados, liberar la sala y confirmar el
   cierre sin esperar a la base. Guardar fuera del bloqueo con plazo acotado,
   una transacción y un identificador estable por partida. Repetir el cierre
   no duplica resultados. Si falla, revertir, informar al docente y descartar
   la copia. Un fallo o reinicio puede perder el reporte.
4. Leer el reporte solo para el docente autenticado, filtrando siempre por
   el tenant del contexto. Usar [el modelo de datos](../02-arquitectura/modelo-de-datos.md).
   Nunca guardar identificadores de alumnos, respuestas individuales, ranking ni datos
   de alumnos, incluidos los registros del servidor y del proveedor.
5. Usar [ChameleonDB](https://chameleondb.dev/) como CLI de desarrollo y
   revisión del esquema según el [ADR-0015](ADR-0015-independencia-de-proyectos.md).
   Fijar una versión publicada y probar las actualizaciones antes de adoptarlas.
   Versionar el modelo `.cham`, revisar el SQL generado
   y comprobarlo contra PostgreSQL descartable. Usar el Vault y el diario
   para verificar versiones en el laboratorio. La aplicación no enlaza la
   biblioteca, no ejecuta la CLI ni migra al arrancar.
6. En despliegue, el operador aplica SQL versionado y revisado con un rol
   de migraciones separado. Registrar cada versión aplicada una sola vez.
   Documentar cualquier SQL complementario y probar el esquema resultante.
   Mientras rija la [advertencia de la alpha](https://github.com/chameleon-db/chameleondb),
   mantener la CLI aislada de datos y credenciales reales.

## Justificación

PostgreSQL permite elegir entre operación propia y servicio administrado sin
mantener dos implementaciones. El esquema de aulaQuiz aporta casos concretos
de claves compuestas, integridad entre tenants y evolución con datos existentes.
La [evaluación de ChameleonDB](../06-operacion/chameleondb.md) separa resultados
reproducibles de capacidades pendientes.

## Consecuencias

- Se conserva la posibilidad de autoalojar. Hay que provisionar PostgreSQL,
  gestionar permisos y probar la restauración de copias.
- Hay que medir la capacidad y el costo del [despliegue](../02-arquitectura/despliegue.md).
  El financiamiento voluntario no condiciona el acceso.
- El aislamiento futuro entre docentes requiere otro ADR. En v1 cada instancia
  usa su propia base y credenciales. Compartir el valor `default` en una misma
  base entre instancias mezclaría reportes.

## Alternativas consideradas

- **SQLite embebido (ADR-0012).** Facilita distribuir un ejecutable autónomo.
  El objetivo de operar una instancia alojada permite asumir el costo de una base.
- **Dos motores.** Duplican migraciones y pruebas para el mismo reporte.
- **Usar el cliente Go de ChameleonDB en la partida.** Agrega una dependencia
  a un flujo que debe funcionar enteramente en memoria.

## Alcance de la decisión

El [esquema objetivo](../../database/schema.expected.sql) define los requisitos
de aulaQuiz independientemente de lo que genere la CLI. El modelo experimental
no sustituye ese contrato. Si faltan restricciones, se aplica ADR-0015 y se
verifica el resultado completo antes de desplegarlo.

H4 se limita al estado de partida. H10–H12 permiten solo estadísticas y
metadatos del quiz en PostgreSQL con aislamiento por instancia y tenant
obtenido del contexto. La decisión cubre la selección de motor y herramienta
de diseño. La implementación del repositorio y la selección del driver siguen
pendientes.

## Validaciones previas al lanzamiento

- Verificar instalación y actualización con datos sintéticos, restauración,
  aislamiento, reporte y cierre con base caída.
- Medir 200 alumnos y un docente con y sin base disponible, con p95 de
  confirmación de respuesta inferior a 200 ms.
