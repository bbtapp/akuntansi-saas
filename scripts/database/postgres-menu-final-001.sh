#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="/workspaces/akuntansi-saas"
BACKEND="$ROOT/backend"
BACKUP="$ROOT/.patch-backups/POSTGRES-MENU-FINAL-001"
LOG="/tmp/postgres-menu-final-001.log"

mkdir -p "$BACKUP"

exec >> "$LOG" 2>&1

echo
echo "============================================================"
echo " POSTGRESQL + LARAVEL + MENU — FINAL SETUP"
echo " $(date)"
echo "============================================================"

trap '
echo
echo "============================================================"
echo " FATAL ERROR"
echo " LINE    : $LINENO"
echo " COMMAND : $BASH_COMMAND"
echo " TIME    : $(date)"
echo " LOG     : '"$LOG"'"
echo "============================================================"
exit 1
' ERR

# ============================================================
# 0. BASIC VALIDATION
# ============================================================

echo
echo "[0] BASIC VALIDATION"

test -d "$BACKEND"
test -f "$BACKEND/artisan"
test -f "$BACKEND/.env"

cd "$BACKEND"

echo "Laravel backend = OK"
echo "artisan          = OK"
echo ".env             = OK"

# ============================================================
# 1. PHP + PDO PGSQL
# ============================================================

echo
echo "[1] PHP / PDO PostgreSQL"

PHP_VERSION="$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION.".".PHP_RELEASE_VERSION;')"

echo "PHP=$PHP_VERSION"

if [ "$PHP_VERSION" != "8.4.15" ]; then
    echo "ERROR: PHP aktif bukan 8.4.15"
    exit 10
fi

php -r '
$drivers = PDO::getAvailableDrivers();

echo "PDO drivers:" . PHP_EOL;
print_r($drivers);

if (!in_array("pgsql", $drivers, true)) {
    echo "ERROR: PDO PostgreSQL tidak aktif." . PHP_EOL;
    exit(11);
}

echo "PDO_PGSQL=OK" . PHP_EOL;
'

# ============================================================
# 2. POSTGRES CLIENT
# ============================================================

echo
echo "[2] PostgreSQL client"

command -v psql >/dev/null 2>&1

psql --version

# ============================================================
# 3. ROOT / RUNUSER CAPABILITY
# ============================================================

echo
echo "[3] PostgreSQL administrative access"

sudo -n true

echo "sudo NOPASSWD = OK"

RUNUSER="/usr/sbin/runuser"

if [ ! -x "$RUNUSER" ]; then
    RUNUSER="/sbin/runuser"
fi

if [ ! -x "$RUNUSER" ]; then
    echo "ERROR: runuser tidak ditemukan."
    exit 20
fi

echo "runuser=$RUNUSER"

# TEST PALING PENTING
sudo -n "$RUNUSER" -u postgres -- \
    /usr/bin/psql \
    -c "SELECT current_user;" \
    | grep -q postgres

echo "postgres administrative access = OK"

# ============================================================
# 4. POSTGRES SERVER
# ============================================================

echo
echo "[4] PostgreSQL server"

pg_lsclusters

if ! pg_isready -h 127.0.0.1 -p 5432 >/dev/null 2>&1; then

    echo "PostgreSQL belum ready."

    sudo -n pg_ctlcluster 16 main start || true

    for i in $(seq 1 30); do

        if pg_isready \
            -h 127.0.0.1 \
            -p 5432 \
            >/dev/null 2>&1
        then
            break
        fi

        sleep 1

    done

fi

if ! pg_isready \
    -h 127.0.0.1 \
    -p 5432 \
    >/dev/null 2>&1
then

    echo "ERROR: PostgreSQL 127.0.0.1:5432 tidak ready."
    exit 21
fi

echo "PostgreSQL 127.0.0.1:5432 = READY"

# ============================================================
# 5. BACKUP .ENV
# ============================================================

echo
echo "[5] Backup Laravel configuration"

cp .env \
   "$BACKUP/.env.before.$(date +%Y%m%d_%H%M%S).bak"

if [ -f database/database.sqlite ]; then

    cp database/database.sqlite \
       "$BACKUP/database.sqlite.before.$(date +%Y%m%d_%H%M%S).bak"

fi

echo "Backup = OK"

# ============================================================
# 6. POSTGRES USER
# ============================================================

echo
echo "[6] Configure postgres user"

sudo -n "$RUNUSER" -u postgres -- \
    /usr/bin/psql \
    -v ON_ERROR_STOP=1 \
    -c "ALTER USER postgres WITH PASSWORD 'postgres';"

echo "postgres password = SET"

# ============================================================
# 7. DATABASE
# ============================================================

echo
echo "[7] Configure akuntansi_saas database"

DB_EXISTS="$(
    sudo -n "$RUNUSER" -u postgres -- \
        /usr/bin/psql \
        -tAc \
        "SELECT 1 FROM pg_database WHERE datname='akuntansi_saas';" \
        | tr -d '[:space:]'
)"

if [ "$DB_EXISTS" = "1" ]; then

    echo "akuntansi_saas = EXISTS"

else

    sudo -n "$RUNUSER" -u postgres -- \
        /usr/bin/createdb \
        akuntansi_saas

    echo "akuntansi_saas = CREATED"

fi

# ============================================================
# 8. TEST TCP PASSWORD
# ============================================================

echo
echo "[8] PostgreSQL TCP authentication"

PGPASSWORD="postgres" \
    /usr/bin/psql \
    -h 127.0.0.1 \
    -p 5432 \
    -U postgres \
    -d akuntansi_saas \
    -v ON_ERROR_STOP=1 \
    -c "SELECT current_database(), current_user;"

echo "TCP authentication = OK"

# ============================================================
# 9. CONFIGURE LARAVEL .ENV
# ============================================================

echo
echo "[9] Laravel → PostgreSQL"

python3 <<'PY'
from pathlib import Path

p = Path(".env")
text = p.read_text()

settings = {
    "DB_CONNECTION": "pgsql",
    "DB_HOST": "127.0.0.1",
    "DB_PORT": "5432",
    "DB_DATABASE": "akuntansi_saas",
    "DB_USERNAME": "postgres",
    "DB_PASSWORD": "postgres",
}

lines = text.splitlines()
result = []
found = set()

for line in lines:

    replaced = False

    for key, value in settings.items():

        if line.startswith(key + "="):

            result.append(f"{key}={value}")
            found.add(key)
            replaced = True
            break

    if not replaced:
        result.append(line)

for key, value in settings.items():

    if key not in found:
        result.append(f"{key}={value}")

p.write_text("\n".join(result) + "\n")
PY

echo "Laravel .env = PostgreSQL"

# ============================================================
# 10. CLEAR CACHE
# ============================================================

echo
echo "[10] Laravel cache"

php artisan optimize:clear

# ============================================================
# 11. VERIFY LARAVEL CONNECTION
# ============================================================

echo
echo "[11] Laravel PostgreSQL connection"

php artisan tinker --execute='

echo "driver="
    . config("database.default")
    . PHP_EOL;

echo "database="
    . config("database.connections.pgsql.database")
    . PHP_EOL;

echo "host="
    . config("database.connections.pgsql.host")
    . PHP_EOL;

DB::connection("pgsql")->getPdo();

echo "PDO_CONNECTION=OK"
    . PHP_EOL;

echo "REAL_DRIVER="
    . DB::connection("pgsql")->getDriverName()
    . PHP_EOL;

echo "REAL_DATABASE="
    . DB::connection("pgsql")->getDatabaseName()
    . PHP_EOL;

'

# ============================================================
# 12. MIGRATION
# ============================================================

echo
echo "[12] Laravel migrations"

php artisan migrate --force

echo "Migration command = OK"

# ============================================================
# 13. VERIFY MENU TABLES
# ============================================================

echo
echo "[13] Verify Menu tables"

php artisan tinker --execute='

use Illuminate\Support\Facades\Schema;

$tables = [
    "menus",
    "menu_favorites",
    "menu_bookmarks",
    "menu_histories",
    "menu_drafts",
];

$failed = false;

foreach ($tables as $table) {

    $exists = Schema::hasTable($table);

    echo $table
        . "="
        . ($exists ? "OK" : "MISSING")
        . PHP_EOL;

    if (!$exists) {
        $failed = true;
    }
}

if ($failed) {
    exit(30);
}

echo "ALL_MENU_TABLES=OK"
    . PHP_EOL;

'

# ============================================================
# 14. MENU DATABASE TEST
# ============================================================

echo
echo "[14] Menu database test"

php artisan tinker --execute='

use Illuminate\Support\Facades\DB;

$total = DB::table("menus")->count();

echo "MENU_TOTAL="
    . $total
    . PHP_EOL;

echo "MENU_DATABASE="
    . DB::connection()->getDatabaseName()
    . PHP_EOL;

echo "MENU_DRIVER="
    . DB::connection()->getDriverName()
    . PHP_EOL;

'

# ============================================================
# 15. API ROUTES
# ============================================================

echo
echo "[15] Menu API routes"

php artisan route:list --path=api/menus

# ============================================================
# 16. FINAL CONFIG
# ============================================================

echo
echo "[16] FINAL CONFIGURATION"

php artisan tinker --execute='

echo "FINAL_DRIVER="
    . DB::connection()->getDriverName()
    . PHP_EOL;

echo "FINAL_DATABASE="
    . DB::connection()->getDatabaseName()
    . PHP_EOL;

DB::connection()->getPdo();

echo "FINAL_CONNECTION=OK"
    . PHP_EOL;

'

# ============================================================
# 17. FINAL
# ============================================================

echo
echo "============================================================"
echo " SUCCESS — POSTGRES + LARAVEL + MENU"
echo "============================================================"

echo
echo "PHP          : $PHP_VERSION"
echo "PostgreSQL   : 16"
echo "Host         : 127.0.0.1"
echo "Port         : 5432"
echo "Database     : akuntansi_saas"
echo "User         : postgres"
echo "PDO pgsql    : OK"
echo "Laravel DB   : pgsql"
echo "Menu tables  : OK"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Log:"
echo "$LOG"

echo
echo "Finished:"
date

