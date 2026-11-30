# Guía de despliegue

> **Nota de alcance (v1):** AulaQuiz se despliega como un único binario Go en una instancia Linux detrás de un proxy inverso HTTPS, sin Redis ni base de datos externa (ver [RNF-07](./01-requerimientos/requerimientos-no-funcionales.md) y [`AGENTS.md`](../AGENTS.md) §2 y §9). Los logs se emiten en texto plano a `stdout` y quedan capturados por `journald`. El código Go y el binario aún no se encuentran en `main`, por lo que las rutas y comandos de ejemplo corresponden a la arquitectura definida en los ADRs.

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

## 2. Variables de entorno y unidad `systemd`

Generá el token estático del docente para v1:

```bash
openssl rand -hex 32
```

Creá `/etc/aulaquiz/aulaquiz.env` con permisos `0640` (`root:aulaquiz`):

```ini
PORT=8080
QUIZ_PATH=/etc/aulaquiz/quizzes/clase.json
TEACHER_TOKEN=reemplazar_con_token_generado
```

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

## 3. Proxy inverso (Nginx) y timeouts de WebSocket

La terminación TLS se resuelve en el proxy inverso, que reenvía el tráfico HTTP y WebSocket hacia `127.0.0.1:8080`. Según el [ADR-0002](./03-adr/ADR-0002-transporte-websocket.md), el servidor mantiene las conexiones con `ping/pong` cada 20 s, por lo que los timeouts de lectura y escritura del proxy deben ser superiores (por ejemplo, `75s`) para evitar cortes prematuros:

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

## 4. Backup de `data/` (cuando aplique ADR-0012)

El estado de las salas en vivo reside exclusivamente en memoria: reiniciar el servicio termina cualquier partida activa.

Cuando se habilite la persistencia de estadísticas agregadas en SQLite ([ADR-0012](./03-adr/ADR-0012-persistencia-estadisticas-sqlite.md), modo WAL y sin datos personales de alumnos), la base de la Fase 1 (`tenant_id = "default"`) se ubicará en `/var/lib/aulaquiz/data/tenants/default.db`.

Para hacer un respaldo consistente en caliente (capturando también el WAL) o en frío:

```bash
# Backup online recomendado (sin detener el servicio)
sudo sqlite3 /var/lib/aulaquiz/data/tenants/default.db \
  ".backup '/var/backups/aulaquiz/default-$(date +%F).db'"

# Verificar integridad del respaldo
sqlite3 "/var/backups/aulaquiz/default-$(date +%F).db" "PRAGMA integrity_check;"
```

Si preferís copiar el archivo con `cp`, primero detené el servicio (`sudo systemctl stop aulaquiz`) para evitar inconsistencias con el WAL. Además, respaldá periódicamente los archivos JSON de `/etc/aulaquiz/quizzes/`.

## 5. Rotación de `TEACHER_TOKEN`

En v1, `TEACHER_TOKEN` se lee desde la variable de entorno al iniciar el proceso, por lo que rotarlo **requiere reiniciar** el servicio (`systemctl restart aulaquiz`).

1. Generá un nuevo token:
   ```bash
   openssl rand -hex 32
   ```
2. Actualizá el valor de `TEACHER_TOKEN` en `/etc/aulaquiz/aulaquiz.env`.
3. Reiniciá el servicio fuera del horario de clase para no interrumpir salas activas en memoria:
   ```bash
   sudo systemctl restart aulaquiz
   ```
