#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="/workspaces/akuntansi-saas"
LOG="/tmp/postgres-server-001.log"
BACKUP="$ROOT/.patch-backups/POSTGRES-SERVER-001"

mkdir -p "$BACKUP"

exec >> "$LOG" 2>&1

echo "================================================"
echo " POSTGRESQL SERVER SETUP"
echo "$(date)"
echo "================================================"

trap '
echo
echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
echo "ERROR"
echo "LINE=$LINENO"
echo "COMMAND=$BASH_COMMAND"
echo "$(date)"
echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
' ERR

# ========================================================
# 1. CHECK CLIENT
# ========================================================

echo
echo "[1] PostgreSQL client"

if ! command -v psql >/dev/null 2>&1; then

    echo "psql belum tersedia."

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get update -y

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y postgresql-client

fi

psql --version

# ========================================================
# 2. CHECK SERVER
# ========================================================

echo
echo "[2] PostgreSQL server package"

if dpkg -s postgresql >/dev/null 2>&1; then

    echo "PostgreSQL server sudah terpasang."

else

    echo "PostgreSQL server belum terpasang."

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get update -y

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y postgresql postgresql-contrib

fi

# ========================================================
# 3. CHECK VERSION
# ========================================================

echo
echo "[3] PostgreSQL version"

psql --version

# ========================================================
# 4. FIND CLUSTER
# ========================================================

echo
echo "[4] PostgreSQL clusters"

if command -v pg_lsclusters >/dev/null 2>&1; then

    pg_lsclusters || true

else

    echo "pg_lsclusters tidak tersedia."

fi

# ========================================================
# 5. START POSTGRESQL
# ========================================================

echo
echo "[5] Start PostgreSQL"

if command -v pg_ctlcluster >/dev/null 2>&1; then

    CLUSTER_INFO="$(pg_lsclusters 2>/dev/null | awk 'NR>1 && $4=="down" {print $1":"$2; exit}')"

    if [ -n "$CLUSTER_INFO" ]; then

        CLUSTER_VERSION="${CLUSTER_INFO%%:*}"
        CLUSTER_NAME="${CLUSTER_INFO##*:}"

        echo "Starting cluster:"
        echo "$CLUSTER_VERSION $CLUSTER_NAME"

        sudo pg_ctlcluster \
            "$CLUSTER_VERSION" \
            "$CLUSTER_NAME" \
            start

    else

        echo "Tidak menemukan cluster down."

    fi

fi

# Fallback
sudo service postgresql start 2>/dev/null || true

# ========================================================
# 6. WAIT SERVER
# ========================================================

echo
echo "[6] Wait PostgreSQL"

READY=0

for i in $(seq 1 30); do

    if pg_isready \
        -h 127.0.0.1 \
        -p 5432 \
        >/dev/null 2>&1; then

        READY=1
        echo "PostgreSQL READY."
        break

    fi

    echo "Waiting... $i/30"
    sleep 2

done

if [ "$READY" != "1" ]; then

    echo
    echo "ERROR: PostgreSQL belum READY."

    echo
    echo "Clusters:"
    pg_lsclusters || true

    echo
    echo "Processes:"
    ps aux | grep '[p]ostgres' || true

    exit 20

fi

# ========================================================
# 7. SET POSTGRES PASSWORD
# ========================================================

echo
echo "[7] PostgreSQL user"

sudo -u postgres psql \
    -c "ALTER USER postgres WITH PASSWORD 'postgres';"

echo "postgres password configured."

# ========================================================
# 8. CREATE DATABASE
# ========================================================

echo
echo "[8] Database akuntansi_saas"

if sudo -u postgres psql \
    -tAc "SELECT 1 FROM pg_database WHERE datname='akuntansi_saas';" \
    | grep -q 1; then

    echo "Database sudah ada."

else

    sudo -u postgres createdb akuntansi_saas

    echo "Database dibuat."

fi

# ========================================================
# 9. TEST TCP + PASSWORD
# ========================================================

echo
echo "[9] Test TCP connection"

export PGPASSWORD="postgres"

pg_isready \
    -h 127.0.0.1 \
    -p 5432

echo
echo "[10] Test PostgreSQL authentication"

psql \
    -h 127.0.0.1 \
    -p 5432 \
    -U postgres \
    -d akuntansi_saas \
    -c "SELECT version();"

# ========================================================
# 10. CHECK DATABASE
# ========================================================

echo
echo "[11] Database information"

psql \
    -h 127.0.0.1 \
    -p 5432 \
    -U postgres \
    -d akuntansi_saas \
    -c "\conninfo"

# ========================================================
# 11. FINAL
# ========================================================

unset PGPASSWORD

echo
echo "================================================"
echo " POSTGRESQL SERVER READY"
echo "================================================"

echo
echo "HOST=127.0.0.1"
echo "PORT=5432"
echo "DATABASE=akuntansi_saas"
echo "USERNAME=postgres"

echo
echo "Password untuk local development:"
echo "postgres"

echo
echo "LOG:"
echo "$LOG"

echo
echo "FINISHED:"
date
