# Guía de despliegue

> **Estado de la guía y referencias:** Esta guía traduce las decisiones de la [especificación de despliegue](./02-arquitectura/despliegue.md) y del [ADR-0014 (PostgreSQL y ChameleonDB)](./03-adr/ADR-0014-postgresql-chameleondb.md).
>
> **Distinción entre instrucciones planificadas y probadas:**
> - **Ya disponible para probar hoy (tras #55 y cierre de #5):** el servidor base en Go ya compila y valida `PORT`, `QUIZ_PATH`, `ALLOWED_ORIGIN` y `TEACHER_TOKEN`.
> - **Pendiente antes del piloto:** la conexión mediante `DATABASE_URL` y las migraciones SQL versionadas y revisadas (**#32**), el ping periódico de WebSocket, la validación operativa completa de `systemd`/Nginx/respaldos en entorno real, la prueba de carga de 200 estudiantes y la simulación de caída de base de datos (ver sección [Validación pendiente antes del piloto](#6-validación-pendiente-antes-del-piloto)).

## Modalidades de despliegue

AulaQuiz contempla dos modalidades de operación:

1. **Modalidad alojada (opción principal para el piloto):** operada por el equipo del proyecto o la institución sobre un VPS Linux o plataforma gestionada (por ejemplo, Railway), con un costo de referencia objetivo de **USD 5/mes**. El docente solo necesita un navegador, la URL de la instancia y su `TEACHER_TOKEN`, sin administrar servidores ni bases de datos.
2. **Instalación propia (on-premise):** operada por un docente técnico o por el área de sistemas de la institución en infraestructura propia (servidor Linux + PostgreSQL), siguiendo los pasos de esta guía.

---

## 1. Compilar y copiar el binario

Compilá el binario para Linux desde la raíz del repositorio y prepará el usuario de sistema y los directorios en el servidor:

```bash
# En la máquina de compilación
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -o dist/aulaquiz ./cmd/aulaquiz
```

En el servidor de destino:

```bash
# Crear usuario de sistema sin shell interactivo
sudo useradd --system --home-dir /var/lib/aulaquiz --shell /usr/sbin/nologin aulaquiz

# Crear directorios para binario, configuración y respaldos
sudo mkdir -p /opt/aulaquiz/bin /etc/aulaquiz/quizzes /var/backups/aulaquiz
sudo chown -R root:aulaquiz /etc/aulaquiz
sudo chmod 0750 /etc/aulaquiz /etc/aulaquiz/quizzes

# Copiar el binario y el archivo JSON del quiz
sudo install -m 0755 dist/aulaquiz /opt/aulaquiz/bin/aulaquiz
sudo install -m 0640 -g aulaquiz clase.json /etc/aulaquiz/quizzes/clase.json
```

---

## 2. Variables de entorno y unidad `systemd`

Generá el token estático del docente para la instancia:

```bash
openssl rand -hex 32
```

Creá `/etc/aulaquiz/aulaquiz.env` con permisos `0640` (`root:aulaquiz`) usando valores de marcador seguros (sin credenciales reales):

```ini
PORT=8080
QUIZ_PATH=/etc/aulaquiz/quizzes/clase.json
ALLOWED_ORIGIN=https://quiz.ejemplo.edu
TEACHER_TOKEN=reemplazar_con_token_generado
DATABASE_URL=postgres://aulaquiz_app:reemplazar_con_clave_app@db.ejemplo.edu:5432/aulaquiz?sslmode=require
```

Descripción de las 5 variables de entorno:

- `PORT`: puerto HTTP/WebSocket en el que escucha el binario Go (valor por defecto: `8080`).
- `QUIZ_PATH`: ruta al archivo JSON del cuestionario cargado al iniciar la instancia.
- `ALLOWED_ORIGIN`: origen exacto permitido para conexiones WebSocket (esquema + dominio + puerto si aplica, por ejemplo `https://quiz.ejemplo.edu`).
- `TEACHER_TOKEN`: secreto de la instancia para autenticar al docente; **nunca debe compartirse entre docentes** ni reutilizarse entre instancias distintas.
- `DATABASE_URL`: cadena de conexión PostgreSQL para el **rol de aplicación sin permisos DDL**. Para bases de datos remotas (o en plataformas gestionadas), exigir siempre TLS (`sslmode=require` o superior).

```bash
sudo chmod 0640 /etc/aulaquiz/aulaquiz.env
sudo chown root:aulaquiz /etc/aulaquiz/aulaquiz.env
```

Creá la unidad `/etc/systemd/system/aulaquiz.service`:

```ini
[Unit]
Description=AulaQuiz server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=aulaquiz
Group=aulaquiz
WorkingDirectory=/var/lib/aulaquiz
StateDirectory=aulaquiz
EnvironmentFile=/etc/aulaquiz/aulaquiz.env
ExecStart=/opt/aulaquiz/bin/aulaquiz
Restart=on-failure
RestartSec=3

# Endurecimiento básico
NoNewPrivileges=true
PrivateTmp=true
ProtectHome=true
ProtectSystem=strict

[Install]
WantedBy=multi-user.target
```

Habilitá e iniciá el servicio, y verificá los logs en `journald`:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now aulaquiz
journalctl -u aulaquiz -f
```

---

## 3. Réplica única, proxy inverso HTTPS/WSS y logs sin datos sensibles

### Réplica única y aislamiento de pilotos

AulaQuiz debe ejecutarse como **una única réplica** por instancia: el estado de las salas en vivo reside exclusivamente en memoria (según ADR-0004), por lo que no se debe escalar horizontalmente detrás de un balanceador ni reiniciar el proceso durante una clase.

- Cualquier reinicio o actualización termina las partidas activas en curso; programá mantenimientos y reinicios **fuera del horario de clase**.
- Cada piloto o docente independiente debe contar con su **propia instancia, base de datos PostgreSQL y secretos** (`TEACHER_TOKEN` y credenciales de `DATABASE_URL` separados).

### Proxy inverso (Nginx) y timeouts de WebSocket

La terminación TLS (HTTPS/WSS) se resuelve en el proxy inverso, que reenvía el tráfico HTTP y WebSocket hacia `127.0.0.1:8080`. Según el [ADR-0002](./03-adr/ADR-0002-transporte-websocket.md), el servidor mantiene las conexiones con `ping/pong` cada 20 s, por lo que los timeouts de lectura y escritura del proxy deben ser superiores (por ejemplo, `75s`) para evitar cortes prematuros:

```nginx
server {
    listen 443 ssl http2;
    server_name quiz.ejemplo.edu;

    ssl_certificate     /etc/letsencrypt/live/quiz.ejemplo.edu/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/quiz.ejemplo.edu/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_buffering off;
        proxy_read_timeout 75s;
        proxy_send_timeout 75s;
    }
}
```

### Revisión de logs y privacidad

Antes de habilitar el piloto, revisá la configuración de logs en las **tres capas** (aplicación Go / `journald`, proxy inverso Nginx y proveedor de hosting o plataforma gestionada) para garantizar que:

- No se persistan datos personales de estudiantes ni identificadores de alumnos.
- No se registren direcciones IP de clientes en logs persistentes (en Nginx, ajustá o desactivá `access_log` / formato de log acorde a la política de privacidad).
- Nunca se impriman secretos (`TEACHER_TOKEN`, `DATABASE_URL`) en `stdout`, `stderr`, cabeceras ni trazas de error.

---

## 4. PostgreSQL por instancia, roles, migraciones y respaldos

### Base de datos dedicada y separación de roles

De acuerdo con el [ADR-0014](./03-adr/ADR-0014-postgresql-chameleondb.md):

- Provisioná una **base de datos PostgreSQL dedicada por cada instancia** de AulaQuiz, de modo que los tenants por defecto (`default`) nunca mezclen reportes entre pilotos o docentes.
- Usá **dos roles separados**:
  1. **Rol de migraciones (solo operador):** utilizado exclusivamente por el operador para aplicar las migraciones SQL versionadas y revisadas (generadas desde el flujo de desarrollo con ChameleonDB) y para crear el tenant inicial por defecto.
  2. **Rol de aplicación (sin permisos DDL):** utilizado por el binario Go mediante `DATABASE_URL`, con permisos mínimos de lectura/escritura sobre los datos necesarios (`SELECT`, `INSERT`, `UPDATE`, sin `CREATE`/`ALTER`/`DROP`).
- **El binario Go no ejecuta migraciones automáticas al iniciar.** El operador debe aplicar las migraciones antes de arrancar o actualizar la aplicación.

### Respaldos con `pg_dump` / `pg_restore` y prueba de restauración

Realizá respaldos periódicos de la base de datos PostgreSQL en formato custom (`-Fc`) y de los archivos JSON de cuestionarios en `/etc/aulaquiz/quizzes/`. Para operaciones remotas con `pg_dump`, `createdb` y `pg_restore`, exigí siempre TLS con verificación de certificado y hostname mediante `PGSSLMODE=verify-full` y `PGSSLROOTCERT=/ruta/a/ca.crt` (o `sslmode=verify-full&sslrootcert=/ruta/a/ca.crt` en la URI de conexión), ya que con la configuración por defecto el cliente de PostgreSQL puede conectarse sin cifrado:

```bash
# Respaldo lógico consistente de la base PostgreSQL (sin detener la aplicación)
PGSSLMODE=verify-full PGSSLROOTCERT=/ruta/a/ca.crt pg_dump -Fc --no-owner --no-acl -h db.ejemplo.edu -U aulaquiz_migrator -d aulaquiz \
  -f "/var/backups/aulaquiz/aulaquiz-$(date +%F).dump"

# Respaldo de cuestionarios
sudo tar -czf "/var/backups/aulaquiz/quizzes-$(date +%F).tar.gz" -C /etc/aulaquiz quizzes
```

**Prueba obligatoria de restauración previa al piloto:** antes de iniciar clases reales, verificá el respaldo restaurándolo en una **base de datos separada** (nunca sobre la base productiva) y comprobando que las tablas y registros se recuperan correctamente:

```bash
# Crear base temporal para validar el respaldo
PGSSLMODE=verify-full PGSSLROOTCERT=/ruta/a/ca.crt createdb -h db.ejemplo.edu -U aulaquiz_migrator aulaquiz_restore_test

# Restaurar en la base separada
PGSSLMODE=verify-full PGSSLROOTCERT=/ruta/a/ca.crt pg_restore --no-owner --no-acl -h db.ejemplo.edu -U aulaquiz_migrator \
  -d aulaquiz_restore_test "/var/backups/aulaquiz/aulaquiz-$(date +%F).dump"
```

### Comportamiento ante fallas de PostgreSQL durante una clase

- **Disponibilidad de la partida en vivo:** si PostgreSQL está caído al iniciar el servicio o falla a mitad de la clase, **la partida continúa funcionando en memoria** sin interrumpir a docentes ni estudiantes.
- **Cierre de sala y persistencia asíncrona:** al cerrar la sala, esta se libera inmediatamente en memoria y el guardado de estadísticas agregadas se ejecuta de forma asíncrona con **timeout acotado**, dentro de una **única transacción** y con un **ID de partida idempotente**.
- **Manejo de error en el guardado:** si la persistencia en PostgreSQL falla, la transacción hace `rollback`, se **notifica al docente en la interfaz de usuario (UI)** y se descarta la copia en memoria, **sin almacenar en ningún momento identificadores de estudiantes**.

---

## 5. Rotación de `TEACHER_TOKEN`

`TEACHER_TOKEN` se lee desde la variable de entorno al iniciar el proceso, por lo que rotarlo **requiere reiniciar** el servicio (`systemctl restart aulaquiz`).

1. Generá un nuevo token:
   ```bash
   openssl rand -hex 32
   ```
2. Actualizá el valor de `TEACHER_TOKEN` en `/etc/aulaquiz/aulaquiz.env`.
3. Reiniciá el servicio **fuera del horario de clase** para no interrumpir salas activas en memoria:
   ```bash
   sudo systemctl restart aulaquiz
   ```

---

## 6. Validación pendiente antes del piloto

Estado actual tras el merge de **#55** y el cierre de **#5** (distinción entre lo ya validable hoy y lo pendiente antes del piloto):

- **Ya disponible para probar hoy (#55 mergeado / #5 cerrado):** el servidor base en Go ya compila y valida las variables de entorno `PORT`, `QUIZ_PATH`, `ALLOWED_ORIGIN` y `TEACHER_TOKEN`.
- **Pendiente antes del piloto — Issue #32 (`[4.1]`):** conexión mediante `DATABASE_URL`, definición del ADR del driver Go para PostgreSQL y aplicación de las migraciones SQL versionadas y revisadas (incluyendo creación del tenant por defecto y verificación de permisos del rol de aplicación sin DDL), junto con el ping periódico de WebSocket.
- **Prueba de carga:** validar el comportamiento con **200 estudiantes + 1 docente** concurrentes verificando latencia **p95 < 200 ms**.
- **Simulación de caída de base de datos (DB-down):** comprobar en entorno de pruebas el inicio sin PostgreSQL, la caída durante una partida activa, la liberación inmediata al cerrar la sala, la notificación al docente en la UI ante fallo de guardado y el descarte sin pérdida de privacidad.
