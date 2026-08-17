#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.98RR — HARNESS FINAL REPAIR"
echo "========================================"

SOURCE="98-fixed.sh"
TARGET="98rr.sh"

if [ ! -f "$SOURCE" ]; then
  echo "✗ $SOURCE not found"
  exit 1
fi

cp "$SOURCE" "$TARGET"

python3 <<'PY'
from pathlib import Path

path = Path("98rr.sh")
text = path.read_text()

# ============================================================
# 1. PATCH IDENTITY
# ============================================================

text = text.replace(
    "PATCH000.98R",
    "PATCH000.98RR",
)

text = text.replace(
    "/tmp/patch00098r",
    "/tmp/patch00098rr",
)

# ============================================================
# 2. REPAIR VITEST DISCOVERY
#
# Vitest 4.1.10 in this project rejects --list.
# Use execution output as the discovery source instead.
# ============================================================

old = '''npx vitest \\
  "$TEST_FILE" \\
  --environment jsdom \\
  --list \\
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  grep -c \\
    'Workspace provider initialization semantics >' \\
    "$LOG_DIR/list.log" \\
    || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"
'''

new = '''npx vitest \\
  run \\
  "$TEST_FILE" \\
  --environment jsdom \\
  --reporter=verbose \\
  > "$LOG_DIR/list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/list.log"

TEST_COUNT=$(
  grep -c \\
    -E '^[[:space:]]*[✓×][[:space:]].*Workspace provider initialization semantics >' \\
    "$LOG_DIR/list.log" \\
    || true
)

echo
echo "Vitest discovery exit : $LIST_EXIT"
echo "Tests discovered      : $TEST_COUNT"
'''

if old not in text:
    raise SystemExit(
        "ERROR: expected Vitest discovery block not found"
    )

text = text.replace(old, new)

# ============================================================
# 3. REPAIR TEST #6 FIXTURE ASSUMPTION
#
# Current defaultWorkspaces does not guarantee >=2 enabled
# workspaces. The contract under test needs two selectable
# members, so give this test an explicit local configuration.
# ============================================================

old_test = '''    it(
      "remount with different initial workspace replaces canonical selection",
      () => {
        const enabled =
          enabledWorkspaces()

        expect(enabled.length)
          .toBeGreaterThanOrEqual(2)

        const first =
          renderProvider(
            enabled[0].id,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        first.unmount()

        renderProvider(
          enabled[1].id,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(enabled[1].id)
      },
    )
'''

new_test = '''    it(
      "remount with different initial workspace replaces canonical selection",
      () => {
        const workspaces = [
          {
            id: "initial-first",
            name: "Initial First",
            enabled: true,
          },
          {
            id: "initial-second",
            name: "Initial Second",
            enabled: true,
          },
        ] as const

        const first =
          render(
            <WorkspaceProvider
              workspaces={workspaces}
              initialWorkspaceId={
                workspaces[0].id
              }
            >
              <Probe />
            </WorkspaceProvider>,
          )

        const runtime =
          workspaceRuntimeOwner.peek()!

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(workspaces[0].id)

        first.unmount()

        render(
          <WorkspaceProvider
            workspaces={workspaces}
            initialWorkspaceId={
              workspaces[1].id
            }
          >
            <Probe />
          </WorkspaceProvider>,
        )

        expect(
          workspaceRuntimeOwner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe(workspaces[1].id)
      },
    )
'''

if old_test not in text:
    raise SystemExit(
        "ERROR: expected failing test block not found"
    )

text = text.replace(
    old_test,
    new_test,
)

path.write_text(text)

print("✓ PATCH98RR transformations installed")
PY

echo
echo "[1/4] VERIFY PATCH IDENTITY"

grep -n \
  'PATCH000.98RR' \
  "$TARGET" \
  | head -20

echo
echo "[2/4] VERIFY NO --list"

LIST_REFS=$(
  grep -c \
    -- '--list' \
    "$TARGET" \
    || true
)

echo "Unsupported --list refs : $LIST_REFS"

if [ "$LIST_REFS" -ne 0 ]; then
  echo "✗ unsupported --list remains"
  exit 1
fi

echo "✓ unsupported --list removed"

echo
echo "[3/4] VERIFY TEST REPAIR"

grep -n \
  -A 60 \
  -B 5 \
  'remount with different initial workspace replaces canonical selection' \
  "$TARGET" \
  | head -80

echo
echo "[4/4] SHELL SYNTAX"

bash -n "$TARGET" || exit 1

echo "✓ 98rr.sh syntax clean"

echo
echo "========================================"
echo " PATCH000.98RR READY"
echo "========================================"
echo
echo "PRODUCTION SOURCE MODIFIED : NO"
echo "WORKSPACE SOURCE MODIFIED  : NO"
echo "PLATFORM SOURCE MODIFIED   : NO"
echo
echo "Run:"
echo "  bash 98rr.sh"
echo "========================================"
