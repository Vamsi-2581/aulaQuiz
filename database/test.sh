#!/bin/sh
# Sin red, sin puertos publicados ni directorios del host montados.
set -eu
cd "$(dirname "$0")"
test -r schema.expected.sql && test -r schema.test.sql || exit 1
cat schema.expected.sql schema.test.sql | docker run --rm -i --network none \
    --user postgres --entrypoint sh postgres:16 -ec '
    export PGDATA="$(mktemp -d)" PGHOST=/tmp
    initdb --auth-local=trust --auth-host=reject --no-locale --encoding=UTF8 >/dev/null
    pg_ctl -o "-c listen_addresses= -k /tmp" -w start
    trap "pg_ctl -m fast -w stop" EXIT
    psql -X -v ON_ERROR_STOP=1 -d postgres
'
