#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.06DR — ACTIVE ROUTE HARNESS REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00106d"
BACKUP_DIR=".patch-backups/PATCH001.06D"

SIDEBAR="src/widgets/sidebar/sidebar.tsx"
ROUTE_UTIL="src/shared/navigation/route-semantics.ts"
TEST_DIR="src/shared/navigation/__tests__"
TEST_FILE="$TEST_DIR/route-semantics.test.ts"

rm -rf "$LOG_DIR"
mkdir -p \
  "$LOG_DIR" \
  "$BACKUP_DIR" \
  "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC=$?

PRE_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

echo
echo "[2/9] BACKUP"

cp "$SIDEBAR" \
  "$BACKUP_DIR/sidebar.tsx"

if [ -f "$ROUTE_UTIL" ]; then
  cp "$ROUTE_UTIL" \
    "$BACKUP_DIR/route-semantics.ts"
fi

echo "✓ Sidebar backed up"

echo
echo "[3/9] INSTALL CANONICAL ROUTE SEMANTICS"

cat > "$ROUTE_UTIL" <<'TS'
/**
 * Canonical navigation path semantics.
 *
 * A path is active when:
 *
 * 1. pathname exactly equals path, or
 * 2. pathname is a descendant separated by "/".
 *
 * This intentionally prevents prefix collisions:
 *
 * /sales        -> /sales/orders   true
 * /sales        -> /sales-report   false
 * /inventory    -> /inventory/x    true
 * /              -> /anything      false
 */

export function isNavigationPathActive(
  pathname: string,
  path: string,
): boolean {
  if (pathname === path) {
    return true
  }

  if (path === "/") {
    return false
  }

  return pathname.startsWith(
    `${path}/`,
  )
}
TS

echo "✓ canonical route semantics installed"

echo
echo "[4/9] CONNECT SIDEBAR"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/widgets/sidebar/sidebar.tsx"
)

text = path.read_text()

import_line = (
    'import { resolveIcon } '
    'from "@/shared/lib/icon"\n'
)

new_import = (
    'import { resolveIcon } '
    'from "@/shared/lib/icon"\n'
    'import { isNavigationPathActive } '
    'from "@/shared/navigation/route-semantics"\n'
)

if (
    'from "@/shared/navigation/route-semantics"'
    not in text
):
    if import_line not in text:
        raise SystemExit(
            "resolveIcon import anchor not found"
        )

    text = text.replace(
        import_line,
        new_import,
        1,
    )

start = text.find(
    "function isPathActive("
)

end = text.find(
    "function containsActivePath("
)

if start != -1:
    if end == -1 or end <= start:
        raise SystemExit(
            "containsActivePath anchor not found"
        )

    text = (
        text[:start]
        + text[end:]
    )

text = text.replace(
    "isPathActive(",
    "isNavigationPathActive(",
)

path.write_text(text)
PY

echo "✓ Sidebar connected to canonical route semantics"

echo
echo "[5/9] CREATE SEMANTICS HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  describe,
  expect,
  it,
} from "vitest"

import {
  isNavigationPathActive,
} from "../route-semantics"

describe(
  "navigation active route semantics",
  () => {
    it(
      "matches exact path",
      () => {
        expect(
          isNavigationPathActive(
            "/sales",
            "/sales",
          ),
        ).toBe(true)
      },
    )

    it(
      "matches descendant route",
      () => {
        expect(
          isNavigationPathActive(
            "/sales/orders",
            "/sales",
          ),
        ).toBe(true)
      },
    )

    it(
      "rejects sibling prefix collision",
      () => {
        expect(
          isNavigationPathActive(
            "/sales-report",
            "/sales",
          ),
        ).toBe(false)
      },
    )

    it(
      "rejects textual prefix collision",
      () => {
        expect(
          isNavigationPathActive(
            "/salesman",
            "/sales",
          ),
        ).toBe(false)
      },
    )

    it(
      "root matches root exactly",
      () => {
        expect(
          isNavigationPathActive(
            "/",
            "/",
          ),
        ).toBe(true)
      },
    )

    it(
      "root does not claim every route",
      () => {
        expect(
          isNavigationPathActive(
            "/dashboard",
            "/",
          ),
        ).toBe(false)
      },
    )

    it(
      "inventory parent matches descendant",
      () => {
        expect(
          isNavigationPathActive(
            "/inventory/products/123",
            "/inventory/products",
          ),
        ).toBe(true)
      },
    )

    it(
      "inventory category does not activate products",
      () => {
        expect(
          isNavigationPathActive(
            "/inventory/categories",
            "/inventory/products",
          ),
        ).toBe(false)
      },
    )
  },
)
TS

echo "✓ route semantics harness created"

echo
echo "[6/9] EXECUTE TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter verbose \
  2>&1 \
  | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

TEST_COUNT=$(
  grep -c \
    'navigation active route semantics >' \
    "$LOG_DIR/test.log" \
    || true
)

if [ "$TEST_COUNT" -eq 0 ]; then
  TEST_COUNT=$(
    grep -c \
      '^ ✓ .*route-semantics.test.ts > navigation active route semantics >' \
      "$LOG_DIR/test.log" \
      || true
  )
fi

if [ "$TEST_COUNT" -eq 0 ]; then
  TEST_COUNT=$(
    grep -E \
      'Tests[[:space:]]+8 passed \(8\)' \
      "$LOG_DIR/test.log" \
      | grep -oE \
        '[0-9]+ passed' \
      | grep -oE \
        '[0-9]+' \
      | head -n 1 \
      || true
  )
fi

TEST_COUNT=${TEST_COUNT:-0}

if [ "$TEST_COUNT" -eq 0 ]; then
  TEST_COUNT=$(
    grep -E \
      'Tests[[:space:]]+8 passed \(8\)' \
      "$LOG_DIR/test.log" \
      | grep -oE \
        '[0-9]+ passed' \
      | grep -oE \
        '[0-9]+' \
      | head -n 1 \
      || true
  )
fi

TEST_COUNT=${TEST_COUNT:-0}

echo
echo "Vitest exit      : $TEST_EXIT"
echo "Tests discovered : $TEST_COUNT"

rm -f "$TEST_FILE"

echo "✓ temporary harness removed"

echo
echo "[7/9] AUTHORITY AUDIT"

CANONICAL_IMPORTS=$(
  grep -c \
    'shared/navigation/route-semantics' \
    "$SIDEBAR" \
    || true
)

LOCAL_ACTIVE=$(
  grep -c \
    'function isPathActive' \
    "$SIDEBAR" \
    || true
)

CANONICAL_CALLS=$(
  grep -c \
    'isNavigationPathActive' \
    "$SIDEBAR" \
    || true
)

TREE_REFS=$(
  grep -c \
    'containsActivePath' \
    "$SIDEBAR" \
    || true
)

ARIA_REFS=$(
  grep -c \
    'aria-current' \
    "$SIDEBAR" \
    || true
)

echo "Canonical imports  : $CANONICAL_IMPORTS"
echo "Local active funcs : $LOCAL_ACTIVE"
echo "Canonical calls    : $CANONICAL_CALLS"
echo "Active tree refs   : $TREE_REFS"
echo "aria-current refs  : $ARIA_REFS"

echo
echo "[8/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi

echo
echo "[9/9] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

if \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TEST_COUNT" -eq 8 ]
then
  echo "✓ 8 ACTIVE ROUTE SEMANTICS TESTS PASS"
else
  echo "⚠ ACTIVE ROUTE SEMANTICS TESTS FAILED"
  SUCCESS=0
fi

if \
  [ "$CANONICAL_IMPORTS" -eq 1 ] && \
  [ "$LOCAL_ACTIVE" -eq 0 ] && \
  [ "$CANONICAL_CALLS" -ge 1 ]
then
  echo "✓ CANONICAL ROUTE MATCHER AUTHORITY"
else
  echo "⚠ ROUTE MATCHER AUTHORITY FAILED"
  SUCCESS=0
fi

if [ "$TREE_REFS" -ge 1 ]; then
  echo "✓ RECURSIVE ACTIVE TREE PRESERVED"
else
  echo "⚠ ACTIVE TREE LOST"
  SUCCESS=0
fi

if [ "$ARIA_REFS" -ge 1 ]; then
  echo "✓ LEAF ARIA CURRENT PRESERVED"
else
  echo "⚠ ARIA CURRENT LOST"
  SUCCESS=0
fi

if \
  [ "$TSC_EXIT" -eq 0 ] && \
  [ "$TS_ERRORS" -eq 0 ]
then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  SUCCESS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH001.06D SUCCESS"
else
  echo "⚠ PATCH001.06D FAILED"
fi

echo
echo "ACTIVE ROUTE CONTRACT:"
echo
echo "exact route        : ACTIVE"
echo "descendant route   : ACTIVE"
echo "prefix collision   : INACTIVE"
echo "root descendant    : INACTIVE"
echo "recursive tree     : PRESERVED"
echo "aria-current       : LEAF"
echo
echo "ROUTER AUTHORITY   : NOT MODIFIED"
echo "MODULE REGISTRY    : NOT MODIFIED"
echo "NAVIGATION GRAPH   : NOT MODIFIED"
echo "THEME AUTHORITY    : NOT MODIFIED"
echo
echo "Modified:"
echo "  $ROUTE_UTIL"
echo "  $SIDEBAR"
echo
echo "Backup:"
echo "  $BACKUP_DIR"
echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.07A — DYNAMIC SIDEBAR THEME CONTRACT AUDIT"
fi

echo
echo "========================================"
echo " PATCH001.06D SELESAI"
echo "========================================"

exit $(( SUCCESS == 1 ? 0 : 1 ))
