#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="/workspaces/akuntansi-saas"
BACKEND="$ROOT/backend"
LOG="/tmp/postgres-php84-fix.log"
BACKUP="$ROOT/.patch-backups/POSTGRES-PHP-FIX"

mkdir -p "$BACKUP"

exec > >(tee -a "$LOG") 2>&1

echo "=============================================="
echo " POSTGRES PHP DRIVER FIX"
echo " $(date)"
echo "=============================================="

# -------------------------------------------------
# 1. DETECT PHP AKTIF
# -------------------------------------------------

PHP_BIN="$(command -v php)"

echo
echo "[1] PHP aktif"
echo "PATH=$PHP_BIN"
php -v | head -2

PHP_VERSION="$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')"

echo "VERSION=$PHP_VERSION"

if [ "$PHP_VERSION" != "8.4" ]; then
    echo
    echo "WARNING: PHP aktif bukan 8.4."
    echo "Script akan mengikuti PHP CLI yang benar-benar aktif."
fi

# -------------------------------------------------
# 2. BACKUP
# -------------------------------------------------

echo
echo "[2] Backup"

if [ -f "$BACKEND/.env" ]; then
    cp "$BACKEND/.env" \
       "$BACKUP/env.$(date +%Y%m%d_%H%M%S).bak"
fi

# -------------------------------------------------
# 3. CEK PDO SEBELUM PERBAIKAN
# -------------------------------------------------

echo
echo "[3] PDO sebelum fix"

php -r 'print_r(PDO::getAvailableDrivers());'

echo
echo "pgsql module:"
php -m | grep -Ei 'pgsql|pdo_pgsql' || true

# -------------------------------------------------
# 4. INSTALL DRIVER SESUAI PHP AKTIF
# -------------------------------------------------

echo
echo "[4] Install PostgreSQL PHP extension"

PACKAGE="php${PHP_VERSION}-pgsql"

echo "Package target: $PACKAGE"

sudo apt-get update -y

if apt-cache show "$PACKAGE" >/dev/null 2>&1; then

    echo "Installing $PACKAGE ..."
    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y "$PACKAGE"

else

    echo
    echo "Package $PACKAGE tidak tersedia di repository aktif."
    echo
    echo "Mencari paket PostgreSQL PHP yang tersedia:"

    apt-cache search '^php[0-9.]*-pgsql$' || true

    echo
    echo "Mencoba php-pgsql ..."

    if apt-cache show php-pgsql >/dev/null 2>&1; then
        sudo DEBIAN_FRONTEND=noninteractive \
            apt-get install -y php-pgsql
    else
        echo
        echo "ERROR: PHP PostgreSQL extension tidak tersedia."
        exit 1
    fi

fi

# -------------------------------------------------
# 5. AKTIFKAN MODULE
# -------------------------------------------------

echo
echo "[5] Enable PostgreSQL modules"

sudo phpenmod pgsql pdo_pgsql 2>/dev/null || true

# -------------------------------------------------
# 6. VERIFIKASI
# -------------------------------------------------

echo
echo "[6] PHP modules setelah install"

php -m | grep -Ei 'pgsql|pdo_pgsql' || true

echo
echo "[7] PDO drivers"

php -r 'print_r(PDO::getAvailableDrivers());'

# -------------------------------------------------
# 7. HASIL
# -------------------------------------------------

if php -r 'exit(in_array("pgsql", PDO::getAvailableDrivers(), true) ? 0 : 1);'
then

    echo
    echo "=============================================="
    echo " SUCCESS"
    echo " PDO PostgreSQL AKTIF"
    echo "=============================================="

else

    echo
    echo "=============================================="
    echo " FAILED"
    echo " PDO PostgreSQL BELUM AKTIF"
    echo "=============================================="

    echo
    echo "PHP:"
    php -v | head -2

    echo
    echo "INI:"
    php --ini

    echo
    echo "Extension directory:"
    php -i | grep '^extension_dir' || true

    exit 1
fi

# -------------------------------------------------
# 8. POSTGRES CLIENT
# -------------------------------------------------

echo
echo "[8] PostgreSQL client"

if command -v psql >/dev/null 2>&1; then
    psql --version
else
    echo "psql belum tersedia."
    echo "Install PostgreSQL client..."

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y postgresql-client

    psql --version
fi

echo
echo "=============================================="
echo " FINISHED"
echo " $(date)"
echo "=============================================="

echo
echo "LOG:"
echo "$LOG"

echo
echo "BACKUP:"
echo "$BACKUP"
