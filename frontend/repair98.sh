#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.98R — HARNESS REPAIR"
echo "========================================"

SOURCE="98.sh"
TARGET="98-fixed.sh"

if [ ! -f "$SOURCE" ]; then
  echo "✗ $SOURCE not found"
  exit 1
fi

cp "$SOURCE" "$TARGET"

echo
echo "[1/5] REMOVE UNSUPPORTED VITEST --list"

python3 <<'PY'
from pathlib import Path

path = Path("98-fixed.sh")
text = path.read_text()

text = text.replace(
    "PATCH000.98 — WORKSPACE PROVIDER INITIALIZATION SEMANTICS",
    "PATCH000.98R — WORKSPACE PROVIDER INITIALIZATION SEMANTICS",
)

text = text.replace(
    "PATCH000.98 RESULT",
    "PATCH000.98R RESULT",
)

text = text.replace(
    "✓ PATCH000.98 SUCCESS",
    "✓ PATCH000.98R SUCCESS",
)

text = text.replace(
    "⚠ PATCH000.98 FAILED",
    "⚠ PATCH000.98R FAILED",
)

text = text.replace(
    "PATCH000.98 SELESAI",
    "PATCH000.98R SELESAI",
)

text = text.replace(
    'LOG_DIR="/tmp/patch00098"',
    'LOG_DIR="/tmp/patch00098r"',
)

path.write_text(text)
PY

echo "✓ patch identity updated"

echo
echo "[2/5] SHOW DISCOVERY COMMAND"

grep -n \
  -A 25 \
  -B 5 \
  'TEST DISCOVERY' \
  "$TARGET" \
  | head -60

echo
echo "[3/5] SHOW FAILING TEST SOURCE"

grep -n \
  -A 70 \
  -B 10 \
  'remount with different initial workspace replaces canonical selection' \
  "$TARGET" \
  | head -100

echo
echo "[4/5] SHELL SYNTAX"

bash -n "$TARGET"

if [ $? -ne 0 ]; then
  echo "✗ 98-fixed.sh syntax failed"
  exit 1
fi

echo "✓ 98-fixed.sh syntax clean"

echo
echo "[5/5] REPAIR AUDIT COMPLETE"
echo
echo "========================================"
echo " PATCH000.98R AUDIT COMPLETE"
echo "========================================"
echo
echo "No production source modified."
echo
echo "Generated:"
echo "  $TARGET"
echo
echo "DO NOT RUN 98-fixed.sh YET."
echo "Send the output above first."
echo "========================================"
