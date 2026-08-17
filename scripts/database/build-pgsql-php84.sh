#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="/workspaces/akuntansi-saas"
LOG="/tmp/build-pgsql-php84.log"
WORK="/tmp/php84-pgsql-build"
BACKUP="$ROOT/.patch-backups/PHP84-PGSQL-002"

mkdir -p "$BACKUP"

exec >> "$LOG" 2>&1

echo "================================================"
echo " BUILD PGSQL FOR CODESPACES PHP 8.4"
echo "$(date)"
echo "================================================"

trap '
echo
echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
echo "BUILD ERROR"
echo "LINE=$LINENO"
echo "COMMAND=$BASH_COMMAND"
echo "$(date)"
echo "!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!"
' ERR

# ========================================================
# 1. VERIFY PHP
# ========================================================

echo
echo "[1] VERIFY PHP"

PHP="$(command -v php)"
PHP_VERSION="$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION.".".PHP_RELEASE_VERSION;')"

echo "PHP=$PHP"
echo "VERSION=$PHP_VERSION"

if [ "$PHP_VERSION" != "8.4.15" ]; then
    echo "ERROR: PHP bukan 8.4.15"
    exit 10
fi

echo
php-config --version

echo
phpize --version

# ========================================================
# 2. VERIFY PHP API
# ========================================================

echo
echo "[2] PHP API"

php -i | grep -E \
    '^PHP API|^PHP Extension|^Zend Module|^extension_dir' \
    || true

echo
echo "PDO drivers:"
php -r 'print_r(PDO::getAvailableDrivers());'

# ========================================================
# 3. INSTALL BUILD DEPENDENCIES
# ========================================================

echo
echo "[3] BUILD DEPENDENCIES"

sudo DEBIAN_FRONTEND=noninteractive apt-get update -y

sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
    libpq-dev \
    build-essential \
    pkg-config \
    autoconf \
    re2c \
    bison \
    curl \
    xz-utils

# ========================================================
# 4. DOWNLOAD PHP 8.4.15 SOURCE
# ========================================================

echo
echo "[4] PHP 8.4.15 SOURCE"

rm -rf "$WORK"
mkdir -p "$WORK"

cd "$WORK"

SOURCE="php-8.4.15.tar.xz"
URL="https://www.php.net/distributions/php-8.4.15.tar.xz"

echo "Downloading:"
echo "$URL"

curl -fL \
    --retry 5 \
    --connect-timeout 30 \
    --retry-delay 3 \
    -o "$SOURCE" \
    "$URL"

echo
echo "Download OK"

tar -xf "$SOURCE"

cd "$WORK/php-8.4.15"

echo
echo "Source directory:"
pwd

# ========================================================
# 5. VERIFY EXTENSIONS
# ========================================================

echo
echo "[5] VERIFY PHP EXTENSIONS"

test -d ext/pdo_pgsql
test -d ext/pgsql

echo "ext/pdo_pgsql = OK"
echo "ext/pgsql     = OK"

# ========================================================
# 6. BUILD PDO_PGSQL
# ========================================================

echo
echo "[6] BUILD PDO_PGSQL"

cd ext/pdo_pgsql

phpize

./configure \
    --with-php-config="$(command -v php-config)" \
    --with-pdo-pgsql

make clean >/dev/null 2>&1 || true

make -j"$(nproc)"

echo
echo "PDO_PGSQL build OK"

# ========================================================
# 7. INSTALL PDO_PGSQL
# ========================================================

echo
echo "[7] INSTALL PDO_PGSQL"

sudo make install

# ========================================================
# 8. BUILD PGSQL
# ========================================================

echo
echo "[8] BUILD PGSQL"

cd "$WORK/php-8.4.15/ext/pgsql"

phpize

./configure \
    --with-php-config="$(command -v php-config)" \
    --with-pgsql

make clean >/dev/null 2>&1 || true

make -j"$(nproc)"

echo
echo "PGSQL build OK"

# ========================================================
# 9. INSTALL PGSQL
# ========================================================

echo
echo "[9] INSTALL PGSQL"

sudo make install

# ========================================================
# 10. VERIFY .SO
# ========================================================

echo
echo "[10] VERIFY INSTALLED EXTENSIONS"

EXT_DIR="$(php-config --extension-dir)"

echo "Extension directory:"
echo "$EXT_DIR"

test -f "$EXT_DIR/pdo_pgsql.so"
test -f "$EXT_DIR/pgsql.so"

ls -lh \
    "$EXT_DIR/pdo_pgsql.so" \
    "$EXT_DIR/pgsql.so"

# ========================================================
# 11. BACKUP PHP CUSTOM INI
# ========================================================

echo
echo "[11] PHP CUSTOM INI"

INI_DIR="/usr/local/php/8.4.15/ini/conf.d"

mkdir -p "$INI_DIR"

if [ -f "$INI_DIR/20-pgsql.ini" ]; then

    sudo cp "$INI_DIR/20-pgsql.ini" \
        "$BACKUP/20-pgsql.ini.$(date +%Y%m%d_%H%M%S).bak"

fi

# ========================================================
# 12. CREATE PHP 8.4 INI
# ========================================================

echo
echo "[12] CREATE PGSQL INI"

sudo tee "$INI_DIR/20-pgsql.ini" >/dev/null <<EOF
extension=$EXT_DIR/pdo_pgsql.so
extension=$EXT_DIR/pgsql.so
EOF

sudo cat "$INI_DIR/20-pgsql.ini"

# ========================================================
# 13. VERIFY PHP
# ========================================================

echo
echo "[13] VERIFY PHP 8.4"

php --ini

echo
echo "Modules:"
php -m | grep -Ei 'pgsql|pdo_pgsql'

echo
echo "PDO drivers:"
php -r 'print_r(PDO::getAvailableDrivers());'

# ========================================================
# 14. API COMPATIBILITY
# ========================================================

echo
echo "[14] EXTENSION API"

php -i | grep -E \
    '^PHP API|^PHP Extension|^Zend Module API|^extension_dir' \
    || true

# ========================================================
# 15. FINAL TEST
# ========================================================

echo
echo "[15] FINAL PDO TEST"

php -r '
$drivers = PDO::getAvailableDrivers();

if (!in_array("pgsql", $drivers, true)) {
    fwrite(STDERR, "ERROR: pgsql belum tersedia\n");
    exit(20);
}

echo "PDO_PGSQL=OK\n";
echo "PDO_PGSQL=ACTIVE\n";
'

echo
echo "================================================"
echo " SUCCESS"
echo " PHP 8.4.15 + PDO_PGSQL"
echo "================================================"

echo
echo "LOG:"
echo "$LOG"

echo
echo "BACKUP:"
echo "$BACKUP"

echo
echo "FINISHED:"
date
