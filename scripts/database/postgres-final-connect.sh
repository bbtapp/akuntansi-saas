#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="/workspaces/akuntansi-saas"
BACKEND="$ROOT/backend"
LOG="/tmp/postgres-final-connect.log"
BACKUP="$ROOT/.patch-backups/POSTGRES-FINAL-001"

mkdir -p "$BACKUP"

exec >> "$LOG" 2>&1

echo "================================================"
echo " POSTGRESQL FINAL CONNECTION"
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
# 1. PHP DRIVER
# ========================================================

echo
echo "[1] PHP PostgreSQL driver"

php -r '
$drivers = PDO::getAvailableDrivers();
print_r($drivers);

if (!in_array("pgsql", $drivers, true)) {
    echo "ERROR: pgsql driver tidak aktif." . PHP_EOL;
    exit(1);
}

echo "PDO_PGSQL=OK" . PHP_EOL;
'

# ========================================================
# 2. POSTGRES CLIENT
# ========================================================

echo
echo "[2] PostgreSQL client"

if ! command -v psql >/dev/null 2>&1; then

    echo "psql belum tersedia."
    echo "Install PostgreSQL client..."

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get update -y

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y postgresql-client

fi

psql --version

# ========================================================
# 3. READ LARAVEL ENV
# ========================================================

echo
echo "[3] Read database configuration"

cd "$BACKEND"

set -a
source <(
    grep -E \
    '^(DB_CONNECTION|DB_HOST|DB_PORT|DB_DATABASE|DB_USERNAME|DB_PASSWORD)=' \
    .env \
    || true
)
set +a

DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="${DB_PORT:-5432}"
DB_DATABASE="${DB_DATABASE:-akuntansi_saas}"
DB_USERNAME="${DB_USERNAME:-postgres}"
DB_PASSWORD="${DB_PASSWORD:-}"

echo "HOST=$DB_HOST"
echo "PORT=$DB_PORT"
echo "DATABASE=$DB_DATABASE"
echo "USERNAME=$DB_USERNAME"

# ========================================================
# 4. CHECK POSTGRES SERVER
# ========================================================

echo
echo "[4] PostgreSQL server"

export PGPASSWORD="$DB_PASSWORD"

if ! pg_isready \
    -h "$DB_HOST" \
    -p "$DB_PORT"; then

    echo
    echo "PostgreSQL server tidak tersedia di:"
    echo "$DB_HOST:$DB_PORT"

    echo
    echo "Mencoba mencari PostgreSQL local..."

    ps aux | grep '[p]ostgres' || true

    unset PGPASSWORD

    exit 2
fi

echo "PostgreSQL server READY"

# ========================================================
# 5. TEST ADMIN CONNECTION
# ========================================================

echo
echo "[5] PostgreSQL authentication"

if ! psql \
    -h "$DB_HOST" \
    -p "$DB_PORT" \
    -U "$DB_USERNAME" \
    -d postgres \
    -c "SELECT version();" \
    >/tmp/postgres-version.txt 2>&1; then

    cat /tmp/postgres-version.txt

    unset PGPASSWORD

    echo
    echo "ERROR: PostgreSQL authentication gagal."

    exit 3
fi

cat /tmp/postgres-version.txt

# ========================================================
# 6. CREATE DATABASE
# ========================================================

echo
echo "[6] Database"

DB_EXISTS=$(
    psql \
      -h "$DB_HOST" \
      -p "$DB_PORT" \
      -U "$DB_USERNAME" \
      -d postgres \
      -tAc \
      "SELECT 1 FROM pg_database WHERE datname='$DB_DATABASE';"
)

if [ "$DB_EXISTS" = "1" ]; then

    echo "Database $DB_DATABASE sudah ada."

else

    echo "Database belum ada."
    echo "Membuat $DB_DATABASE ..."

    psql \
      -h "$DB_HOST" \
      -p "$DB_PORT" \
      -U "$DB_USERNAME" \
      -d postgres \
      -c "CREATE DATABASE \"$DB_DATABASE\";"

fi

# ========================================================
# 7. BACKUP ENV
# ========================================================

echo
echo "[7] Backup Laravel .env"

cp .env \
   "$BACKUP/.env.$(date +%Y%m%d_%H%M%S).bak"

# ========================================================
# 8. SET LARAVEL POSTGRES
# ========================================================

echo
echo "[8] Configure Laravel PostgreSQL"

python3 <<PY
from pathlib import Path

p = Path(".env")
text = p.read_text()

values = {
    "DB_CONNECTION": "pgsql",
    "DB_HOST": "$DB_HOST",
    "DB_PORT": "$DB_PORT",
    "DB_DATABASE": "$DB_DATABASE",
    "DB_USERNAME": "$DB_USERNAME",
    "DB_PASSWORD": "$DB_PASSWORD",
}

lines = text.splitlines()

out = []
found = set()

for line in lines:

    changed = False

    for key, value in values.items():

        if line.startswith(key + "="):

            out.append(
                f"{key}={value}"
            )

            found.add(key)
            changed = True
            break

    if not changed:
        out.append(line)

for key, value in values.items():

    if key not in found:
        out.append(
            f"{key}={value}"
        )

p.write_text(
    "\n".join(out) + "\n"
)

PY

# ========================================================
# 9. CLEAR LARAVEL CACHE
# ========================================================

echo
echo "[9] Clear Laravel cache"

php artisan optimize:clear

# ========================================================
# 10. VERIFY LARAVEL CONFIG
# ========================================================

echo
echo "[10] Laravel database"

php artisan tinker --execute='

echo "driver="
    . config("database.default")
    . PHP_EOL;

echo "database="
    . config(
        "database.connections."
        . config("database.default")
        . ".database"
      )
    . PHP_EOL;

echo "real_driver="
    . DB::connection()->getDriverName()
    . PHP_EOL;

echo "real_database="
    . DB::connection()->getDatabaseName()
    . PHP_EOL;

DB::connection()->getPdo();

echo "connection=OK"
    . PHP_EOL;

'

# ========================================================
# 11. MIGRATE
# ========================================================

echo
echo "[11] Laravel migrations"

php artisan migrate --force

# ========================================================
# 12. VERIFY MENU TABLES
# ========================================================

echo
echo "[12] Menu tables"

php artisan tinker --execute='

use Illuminate\Support\Facades\Schema;

$tables = [
    "menus",
    "menu_favorites",
    "menu_bookmarks",
    "menu_histories",
    "menu_drafts",
];

foreach ($tables as $table) {

    echo $table
        . "="
        . (
            Schema::hasTable($table)
                ? "OK"
                : "MISSING"
        )
        . PHP_EOL;
}

'

# ========================================================
# 13. MENU TEST
# ========================================================

echo
echo "[13] Menu PostgreSQL test"

php artisan tinker --execute='

use App\Models\Menu;

$menu = Menu::updateOrCreate(
    [
        "code" => "__POSTGRES_MENU_TEST__",
    ],
    [
        "title" => "PostgreSQL Menu Test",
        "path" => "/postgres-test",
        "route" => "/postgres-test",
        "module" => "system",
        "sort_order" => 999998,
        "level" => 0,
        "visible" => true,
        "enabled" => true,
    ]
);

echo "ID=" . $menu->id . PHP_EOL;
echo "CODE=" . $menu->code . PHP_EOL;
echo "TITLE=" . $menu->title . PHP_EOL;

'

# ========================================================
# 14. READ MENU
# ========================================================

echo
echo "[14] Read Menu"

php artisan tinker --execute='

use App\Models\Menu;

$menus = Menu::orderBy("id")->get();

echo "TOTAL="
    . $menus->count()
    . PHP_EOL;

foreach ($menus as $menu) {

    echo $menu->id
        . " | "
        . $menu->code
        . " | "
        . $menu->title
        . PHP_EOL;
}

'

# ========================================================
# 15. MIGRATION STATUS
# ========================================================

echo
echo "[15] Migration status"

php artisan migrate:status

# ========================================================
# 16. FINAL
# ========================================================

unset PGPASSWORD

echo
echo "================================================"
echo " POSTGRESQL FINAL CONNECTION SUCCESS"
echo "$(date)"
echo "================================================"

echo
echo "LOG:"
echo "$LOG"

echo
echo "BACKUP:"
echo "$BACKUP"

