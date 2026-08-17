#!/usr/bin/env bash
set -euo pipefail

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.86RR4 — ASYNC LIFECYCLE HARNESS REPAIR"
echo "========================================"

SOURCE="86.sh"
TARGET="86rr4-run.sh"

if [ ! -f "$SOURCE" ]; then
  echo "ERROR: $SOURCE not found"
  exit 1
fi

cp "$SOURCE" "$TARGET"

python3 <<'PY'
from pathlib import Path

path = Path("86rr4-run.sh")
text = path.read_text()

text = text.replace(
    "PATCH000.86 — WORKSPACE SNAPSHOT IMMUTABILITY LIFECYCLE VERIFICATION",
    "PATCH000.86RR4 — WORKSPACE SNAPSHOT IMMUTABILITY LIFECYCLE VERIFICATION",
)

text = text.replace(
    "PATCH000.86 RESULT",
    "PATCH000.86RR4 RESULT",
)

# Only modify the generated TypeScript harness.
start_marker = 'cat > "$TEST_FILE" <<\'TS\''
end_marker = '\nTS\n'

start = text.find(start_marker)

if start == -1:
    raise SystemExit("ERROR: test harness start marker not found")

body_start = start + len(start_marker)
end = text.find(end_marker, body_start)

if end == -1:
    raise SystemExit("ERROR: test harness end marker not found")

prefix = text[:body_start]
body = text[body_start:end]
suffix = text[end:]

# Every lifecycle test callback currently has:
#
# it(
#   "...",
#   () => {
#
# Convert only those callbacks, leaving describe/beforeEach/
# afterEach and expect(() => ...) untouched.

lines = body.splitlines()

converted = 0

for i, line in enumerate(lines):
    if line.strip() != "it(":
        continue

    # Find callback after test title.
    for j in range(i + 1, min(i + 8, len(lines))):
        if lines[j].strip() == "() => {":
            indent = lines[j][:len(lines[j]) - len(lines[j].lstrip())]
            lines[j] = indent + "async () => {"
            converted += 1
            break

body = "\n".join(lines)

# Await platform lifecycle operations inside async tests.
body = body.replace(
    "        platform.start()",
    "        await platform.start()",
)

body = body.replace(
    "        platform.stop()",
    "        await platform.stop()",
)

text = prefix + body + suffix
path.write_text(text)

print(f"Async test callbacks converted : {converted}")

if converted != 10:
    raise SystemExit(
        f"ERROR: expected 10 test callbacks, converted {converted}"
    )
PY

echo
echo "[1/6] VERIFY ORIGINAL UNCHANGED"

if cmp -s 86.sh "$TARGET"; then
  echo "ERROR: repaired script identical to original"
  exit 1
else
  echo "✓ original 86.sh preserved"
fi

echo
echo "[2/6] VERIFY ASYNC TEST CALLBACKS"

ASYNC_TESTS="$(
  grep -c 'async () => {' "$TARGET" || true
)"

echo "Async callback refs : $ASYNC_TESTS"

if [ "$ASYNC_TESTS" -lt 10 ]; then
  echo "ERROR: expected at least 10 async callbacks"
  exit 1
fi

echo
echo "[3/6] VERIFY AWAIT START/STOP"

AWAIT_START="$(
  grep -c 'await platform\.start()' "$TARGET" || true
)"

AWAIT_STOP="$(
  grep -c 'await platform\.stop()' "$TARGET" || true
)"

BARE_START="$(
  grep -Ec '^[[:space:]]*platform\.start\(\)[[:space:]]*$' \
    "$TARGET" || true
)"

BARE_STOP="$(
  grep -Ec '^[[:space:]]*platform\.stop\(\)[[:space:]]*$' \
    "$TARGET" || true
)"

echo "Await start refs : $AWAIT_START"
echo "Await stop refs  : $AWAIT_STOP"
echo "Bare start refs  : $BARE_START"
echo "Bare stop refs   : $BARE_STOP"

if [ "$BARE_START" -ne 0 ]; then
  echo "ERROR: bare platform.start() remains"
  exit 1
fi

if [ "$BARE_STOP" -ne 0 ]; then
  echo "ERROR: bare platform.stop() remains"
  exit 1
fi

echo
echo "[4/6] VERIFY SYNC EXPECT CALLBACKS PRESERVED"

grep -n \
  -A 3 \
  'expect(() => {' \
  "$TARGET" || true

echo
echo "[5/6] SHELL SYNTAX"

bash -n "$TARGET"

echo "✓ $TARGET syntax clean"

echo
echo "[6/6] RUN REPAIRED VERIFICATION"

bash "$TARGET"

echo
echo "========================================"
echo " PATCH000.86RR4 SELESAI"
echo "========================================"
