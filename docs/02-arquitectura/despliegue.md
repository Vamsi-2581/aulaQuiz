# Despliegue previsto para el piloto

El [ADR-0014](../03-adr/ADR-0014-postgresql-chameleondb.md) establece dos formas
de operar el mismo software. El proyecto está en diseño. Aún no hay una URL
pública ni un proveedor contratado.

| Modalidad | Quién opera | Qué necesita el docente |
|---|---|---|
| Alojada, opción principal | Proyecto o institución, en VPS o plataforma administrada como Railway | Navegador, URL de la instancia y token docente |
| Instalación propia (on-premise) | Docente técnico o institución | Servidor Go, PostgreSQL propio o administrado, conectividad para los alumnos y gestión de copias |

Cada instancia atiende a un docente con una sala activa de hasta 200 alumnos.
Para pilotos independientes se necesitan instancias con bases y secretos
separados. No compartir el token entre docentes. Reiniciar durante una clase
pierde la sala. Programar actualizaciones fuera de clase.

## Preparación del operador

1. Elegir una región cercana al grupo. Verificar soporte de WebSocket persistente,
   tiempos de inactividad, suspensión, límites de conexiones y costos de transferencia.
   Usar una réplica de la aplicación y evitar reinicios automáticos durante la clase.
2. Provisionar una base PostgreSQL exclusiva. Aplicar el SQL versionado revisado
   con un rol de migración y crear el tenant `default`. Probar la restauración
   de una copia en otra base antes del piloto. La aplicación usa un rol sin DDL.
3. Configurar el proceso Go con assets embebidos. Cargar secretos fuera del repo,
   sin exponerlos al navegador ni a los logs. Usar conexiones cifradas a la base remota.
4. Servir por HTTPS y WSS. Verificar que la aplicación, el proxy y el proveedor
   permitan evitar registros persistentes de IP, tokens y datos de alumnos.
5. Ejecutar el [plan de carga](../06-operacion/plan-de-pruebas-carga.md) y simular
   una caída de PostgreSQL. Confirmar que la clase continúa y el panel avisa
   si se pierde el reporte. El autoalojamiento usa las mismas pruebas.

| Variable prevista | Uso |
|---|---|
| `PORT` | Puerto de escucha, por defecto 8080 |
| `QUIZ_PATH` | Archivo JSON validado al iniciar |
| `ALLOWED_ORIGIN` | Origen exacto de la web para WebSocket |
| `TEACHER_TOKEN` | Secreto docente de la instancia |
| `DATABASE_URL` | Conexión del rol de estadísticas, solo en el servidor |

## Sostenimiento

Comparar el costo mensual completo de cómputo, base, copias y transferencia
con un objetivo inicial de **USD 5 al mes**. Es un presupuesto de prueba,
no una cotización. Registrar el costo medido junto con la latencia y estabilidad
antes de elegir proveedor. Las donaciones voluntarias podrían financiar la
operación sin condicionar el acceso. Integrar cobros queda fuera del MVP.
