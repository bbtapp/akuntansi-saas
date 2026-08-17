#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.98RR2 — FINAL HARNESS REPAIR"
echo "========================================"

SOURCE="98rr.sh"
TARGET="98rr2.sh"

if [ ! -f "$SOURCE" ]; then
  echo "✗ $SOURCE not found"
  exit 1
fi

cp "$SOURCE" "$TARGET"

python3 <<'PY'
from pathlib import Path

path = Path("98rr2.sh")
text = path.read_text()

# ============================================================
# 1. PATCH IDENTITY
# ============================================================

text = text.replace(
    "PATCH000.98RR",
    "PATCH000.98RR2",
)

text = text.replace(
    "/tmp/patch00098rr",
    "/tmp/patch00098rr2",
)

# ============================================================
# 2. REMOVE UNDEFINED <Probe />
#
# The repaired test does not need a context consumer.
# WorkspaceProvider only needs valid children.
# ============================================================

probe_count = text.count("<Probe />")

if probe_count != 2:
    raise SystemExit(
        f"ERROR: expected exactly 2 <Probe /> refs, found {probe_count}"
    )

text = text.replace(
    "<Probe />",
    "<div />",
)

# ============================================================
# 3. REPAIR DISCOVERY COUNT
#
# Current discovery command executes Vitest with verbose output.
# Count discovered test result lines regardless of PASS/FAIL.
#
# Do not require LIST_EXIT=0 here because this phase is being
# used for discovery, not semantic success.
# ============================================================

old_count = """TEST_COUNT=$(
  grep -c \\
    -E '^[[:space:]]*[✓×][[:space:]].*Workspace provider initialization semantics >' \\
    "$LOG_DIR/list.log" \\
    || true
)"""

new_count = """TEST_COUNT=$(
  grep -c \\
    'Workspace provider initialization semantics >' \\
    "$LOG_DIR/list.log" \\
    || true
)"""

if old_count not in text:
    raise SystemExit(
        "ERROR: discovery count block not found"
    )

text = text.replace(
    old_count,
    new_count,
)

# ============================================================
# 4. DISCOVERY SUCCESS = EXACTLY 10 TESTS
#
# Since Vitest 4.1.10 here has no --list, discovery run may
# return non-zero if a discovered test fails.
#
# Therefore discovery validity is based on TEST_COUNT.
# Actual semantic pass remains governed by TEST_EXIT.
# ============================================================

old_gate = """if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
  SUCCESS=0
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 INITIALIZATION TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 INITIALIZATION TESTS"
  SUCCESS=0
fi"""

new_gate = """if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ TEST DISCOVERY PASS"
  echo "✓ 10 INITIALIZATION TESTS DISCOVERED"
else
  echo "⚠ TEST DISCOVERY FAILED"
  echo "⚠ EXPECTED 10 INITIALIZATION TESTS"
  SUCCESS=0
fi"""

if old_gate not in text:
    raise SystemExit(
        "ERROR: discovery result gate not found"
    )

text = text.replace(
    old_gate,
    new_gate,
)

path.write_text(text)

print("Undefined Probe replacements :", probe_count)
print("✓ PATCH98RR2 transformations installed")
PY

echo
echo "[1/5] VERIFY IDENTITY"

grep -n \
  'PATCH000.98RR2' \
  "$TARGET" \
  | head -20

echo
echo "[2/5] VERIFY PROBE REMOVED"

PROBE_REFS=$(
  grep -c \
    '<Probe />' \
    "$TARGET" \
    || true
)

echo "Probe refs : $PROBE_REFS"

if [ "$PROBE_REFS" -ne 0 ]; then
  echo "✗ undefined Probe remains"
  exit 1
fi

echo "✓ undefined Probe removed"

echo
echo "[3/5] VERIFY TEST #6"

grep -n \
  -A 70 \
  -B 5 \
  'remount with different initial workspace replaces canonical selection' \
  "$TARGET" \
  | head -90

echo
echo "[4/5] VERIFY DISCOVERY"

grep -n \
  -A 35 \
  -B 5 \
  'TEST DISCOVERY' \
  "$TARGET" \
  | head -55

echo
echo "[5/5] SHELL SYNTAX"

bash -n "$TARGET" || exit 1

echo "✓ 98rr2.sh syntax clean"

echo
echo "========================================"
echo " PATCH000.98RR2 READY"
echo "========================================"
echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo
echo "Run:"
echo "  bash 98rr2.sh"
echo "========================================"
