#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="/workspaces/akuntansi-saas"
LOG="/tmp/php84-pgsql-native-fix.log"
BACKUP="$ROOT/.patch-backups/PHP84-PGSQL-001"

mkdir -p "$BACKUP"

exec > >(tee -a "$LOG") 2>&1

echo
echo "=============================================="
echo " PHP 8.4 NATIVE PostgreSQL DRIVER FIX"
echo " $(date)"
echo "=============================================="

# =========================================================
# 1. PHP YANG BENAR-BENAR DIPAKAI
# =========================================================

PHP="$(command -v php)"
PHP_REAL="$(readlink -f "$PHP" 2>/dev/null || echo "$PHP")"
PHP_VERSION="$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION.".".PHP_RELEASE_VERSION;')"
PHP_API="$(php -i 2>/dev/null | awk -F'=> ' '/^PHP API/ {print $2; exit}' | tr -d ' ')"
EXT_DIR="$(php -i 2>/dev/null | awk -F'=> ' '/^extension_dir/ {print $2; exit}' | awk '{print $1}')"

echo
echo "[1] PHP"
echo "binary      = $PHP"
echo "real binary = $PHP_REAL"
echo "version     = $PHP_VERSION"
echo "API         = ${PHP_API:-unknown}"
echo "extension   = ${EXT_DIR:-unknown}"

# =========================================================
# 2. PHP INI
# =========================================================

echo
echo "[2] PHP INI"

php --ini

# =========================================================
# 3. CEK DRIVER SAAT INI
# =========================================================

echo
echo "[3] PDO BEFORE"

php -r 'print_r(PDO::getAvailableDrivers());'

php -m | grep -Ei 'pgsql|pdo_pgsql' || true

# =========================================================
# 4. CEK PHP DEVELOPMENT TOOLS
# =========================================================

echo
echo "[4] PHP BUILD TOOLS"

command -v phpize || true
command -v php-config || true

phpize --version 2>/dev/null || true
php-config --version 2>/dev/null || true

# =========================================================
# 5. CEK PHP HEADERS
# =========================================================

echo
echo "[5] PHP HEADERS"

PHP_PREFIX="$(php-config --prefix 2>/dev/null || true)"
PHP_INCLUDES="$(php-config --includes 2>/dev/null || true)"

echo "prefix=$PHP_PREFIX"
echo "includes=$PHP_INCLUDES"

if [ -n "$PHP_PREFIX" ]; then
    find "$PHP_PREFIX" \
        -maxdepth 4 \
        -type f \
        \( -name php.h -o -name zend.h \) \
        -print 2>/dev/null \
        | head -20 || true
fi

# =========================================================
# 6. INSTALL LIBPQ DEVELOPMENT
# =========================================================

echo
echo "[6] PostgreSQL development library"

if command -v apt-get >/dev/null 2>&1; then

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get update -y

    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y \
        libpq-dev \
        build-essential \
        pkg-config \
        autoconf \
        re2c

else

    echo "ERROR: apt-get tidak tersedia."
    exit 1

fi

# =========================================================
# 7. CEK PHPIZE SETELAH DEPENDENCY
# =========================================================

echo
echo "[7] PHPIZE"

if ! command -v phpize >/dev/null 2>&1; then
    echo
    echo "phpize TIDAK tersedia untuk PHP 8.4 custom."
    echo
    echo "Kita tidak akan menggunakan PHP 8.3."
    echo "Mencari phpize yang tersedia:"

    find /home/codespace/.php \
        /usr/local \
        -type f \
        -name phpize \
        -print 2>/dev/null \
        | head -20 || true

    exit 2
fi

PHPIZE_VERSION="$(phpize --version 2>/dev/null | head -1 || true)"

echo "$PHPIZE_VERSION"

# Pastikan phpize versi sama dengan PHP.
if ! phpize --version 2>/dev/null | grep -q "8.4"; then

    echo
    echo "ERROR: phpize bukan PHP 8.4."
    echo "phpize yang aktif:"
    phpize --version || true

    exit 3
fi

# =========================================================
# 8. CEK php-config
# =========================================================

if ! command -v php-config >/dev/null 2>&1; then
    echo
    echo "ERROR: php-config tidak ditemukan."
    exit 4
fi

if ! php-config --version | grep -q '^8\.4'; then
    echo
    echo "ERROR: php-config bukan versi 8.4."
    php-config --version
    exit 5
fi

echo
echo "php-config:"
php-config --version

# =========================================================
# 9. DOWNLOAD PHP SOURCE YANG SAMA
# =========================================================

echo
echo "[8] PHP source"

WORK="/tmp/php84-pgsql-build"

rm -rf "$WORK"
mkdir -p "$WORK"

cd "$WORK"

PHP_SOURCE="php-${PHP_VERSION}"

echo "Downloading PHP source $PHP_VERSION ..."

curl -fL \
    --retry 3 \
    --connect-timeout 20 \
    -o "${PHP_SOURCE}.tar.xz" \
    "https://www.php.net/distributions/${PHP_SOURCE}.tar.xz"

tar -xf "${PHP_SOURCE}.tar.xz"

cd "$PHP_SOURCE"

echo
echo "PHP source:"
pwd

# =========================================================
# 10. BUILD PDO_PGSQL
# =========================================================

echo
echo "[9] Build PDO PostgreSQL"

if [ ! -d ext/pdo_pgsql ]; then
    echo "ERROR: ext/pdo_pgsql tidak ditemukan di PHP source."
    exit 6
fi

cd ext/pdo_pgsql

phpize

./configure \
    --with-php-config="$(command -v php-config)" \
    --with-pdo-pgsql

make -j"$(nproc)"

# =========================================================
# 11. INSTALL PDO_PGSQL
# =========================================================

echo
echo "[10] Install PDO PostgreSQL"

sudo make install

# =========================================================
# 12. BUILD PGSQL
# =========================================================

cd "$WORK/$PHP_SOURCE/ext/pgsql"

echo
echo "[11] Build PostgreSQL extension"

phpize

./configure \
    --with-php-config="$(command -v php-config)" \
    --with-pgsql

make -j"$(nproc)"

# =========================================================
# 13. INSTALL PGSQL
# =========================================================

echo
echo "[12] Install pgsql"

sudo make install

# =========================================================
# 14. DETEKSI EXTENSION DIRECTORY
# =========================================================

cd "$ROOT"

EXT_DIR="$(php -i | awk -F'=> ' '/^extension_dir/ {print $2; exit}' | awk '{print $1}')"

echo
echo "Extension directory:"
echo "$EXT_DIR"

echo
echo "Installed PostgreSQL modules:"

find "$EXT_DIR" \
    -maxdepth 1 \
    -type f \
    -name '*pgsql*.so' \
    -print 2>/dev/null || true

# =========================================================
# 15. BUAT INI KHUSUS PHP CUSTOM
# =========================================================

PHP_INI_DIR="$(php --ini | awk -F': ' '/Scan for additional .ini files in/ {print $2}')"

echo
echo "PHP custom INI directory:"
echo "$PHP_INI_DIR"

if [ -z "$PHP_INI_DIR" ] || [ ! -d "$PHP_INI_DIR" ]; then
    echo
    echo "ERROR: PHP custom INI directory tidak ditemukan."
    exit 7
fi

# Backup existing custom pgsql ini jika ada.
if [ -f "$PHP_INI_DIR/20-pgsql.ini" ]; then
    cp "$PHP_INI_DIR/20-pgsql.ini" \
       "$BACKUP/20-pgsql.ini.bak.$(date +%Y%m%d_%H%M%S)"
fi

cat > "$PHP_INI_DIR/20-pgsql.ini" <<EOF
extension=$EXT_DIR/pdo_pgsql.so
extension=$EXT_DIR/pgsql.so
EOF

echo
echo "Created:"
cat "$PHP_INI_DIR/20-pgsql.ini"

# =========================================================
# 16. VERIFY PHP
# =========================================================

echo
echo "[13] VERIFY PHP 8.4"

php -v | head -2

echo
echo "Modules:"
php -m | grep -Ei 'pgsql|pdo_pgsql' || true

echo
echo "PDO drivers:"
php -r 'print_r(PDO::getAvailableDrivers());'

# =========================================================
# 17. FINAL VALIDATION
# =========================================================

if php -r 'exit(in_array("pgsql", PDO::getAvailableDrivers(), true) ? 0 : 1);'
then

    echo
    echo "=============================================="
    echo " SUCCESS"
    echo " PHP 8.4 + PDO_PGSQL AKTIF"
    echo "=============================================="

else

    echo
    echo "=============================================="
    echo " FAILED"
    echo " PDO_PGSQL BELUM AKTIF"
    echo "=============================================="

    echo
    echo "PHP:"
    php -v | head -3

    echo
    echo "INI:"
    php --ini

    echo
    echo "Extension directory:"
    php -i | grep '^extension_dir' || true

    exit 8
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
