#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.05A — RECURSIVE MENU PROJECTION CONTRACT"
echo "========================================"

LOG_DIR="/tmp/patch00105a"

SERVICE="src/shared/navigation/navigation.service.ts"
MENU_TYPES="src/shared/module/menu.types.ts"
NAV_TYPES="src/shared/navigation/contracts/NavigationItem.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

echo
echo "[2/8] RECURSIVE CONTRACT AUDIT"

CHILDREN_REFS=$(
  grep -c \
    'children.*ModuleMenu' \
    "$MENU_TYPES" \
    || true
)

TOP_SORT_REFS=$(
  grep -c \
    'sort(' \
    "$SERVICE" \
    || true
)

SERVICE_CHILDREN_REFS=$(
  grep -c \
    'children' \
    "$SERVICE" \
    || true
)

echo "ModuleMenu children refs : $CHILDREN_REFS"
echo "Service sort refs        : $TOP_SORT_REFS"
echo "Service children refs    : $SERVICE_CHILDREN_REFS"

echo
echo "[3/8] CURRENT PROJECTION"

cat <<'MODEL'
ModuleRegistry
      │
      ▼
ModuleDefinition[]
      │
      ▼
NavigationService
      │
      ├── filter enabled modules
      ├── sort modules
      └── sort first-level menus
                    │
                    X
             children untouched


Required projection:

ModuleDefinition
      │
      ▼
NavigationService
      │
      ▼
projectMenu(menu)
      │
      ├── immutable menu snapshot
      │
      └── children
             │
             ▼
       recursive projection
             │
             ▼
        sorted by order


Required semantics:

A. Module ordering preserved.

B. First-level menu ordering preserved.

C. Child menu ordering normalized.

D. Arbitrary nesting depth supported.

E. Source ModuleDefinition is not mutated.

F. Source ModuleMenu arrays are not mutated.

G. Empty children remain semantically valid.

H. Missing children remain valid.

I. Disabled-module behavior remains unchanged.

J. NavigationProvider remains projection consumer.

No production repair in PATCH001.05A.
MODEL

echo
echo "[4/8] MODULE GRAPH RECURSION REALITY"

find src/modules \
  -path '*/config/module.ts' \
  -type f \
  -print \
  | sort \
  > "$LOG_DIR/modules.txt"

cat "$LOG_DIR/modules.txt"

echo
echo
echo "children definitions:"

grep -R -n \
  'children:' \
  src/modules \
  --include='module.ts' \
  || true

echo
echo "[5/8] AUTHORITY AUDIT"

REGISTRY_REFS=$(
  grep -c \
    'moduleRegistry' \
    "$SERVICE" \
    || true
)

PROJECTION_REFS=$(
  grep -c \
    'module.navigation.menus' \
    "$SERVICE" \
    || true
)

echo "Service registry refs   : $REGISTRY_REFS"
echo "Service projection refs : $PROJECTION_REFS"

echo
echo "[6/8] DUPLICATE NAVIGATION TYPE AUDIT"

echo
echo "Canonical:"
cat "$NAV_TYPES"

echo
echo "Legacy/alternate:"
if [ -f src/shared/navigation/navigation.types.ts ]; then
  cat src/shared/navigation/navigation.types.ts
else
  echo "not present"
fi

echo
echo "Consumers:"

grep -R -n \
  -E 'navigation\.types|from ["'\''].*navigation.types' \
  src \
  --include='*.ts' \
  --include='*.tsx' \
  || true

echo
echo "[7/8] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' \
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
echo "[8/8] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

if [ "$PRE_TSC" -eq 0 ] &&
   [ "$PRE_ERRORS" -eq 0 ]; then
  echo "✓ BASELINE TYPESCRIPT CLEAN"
else
  echo "⚠ BASELINE TYPESCRIPT FAILED"
  SUCCESS=0
fi

if [ "$CHILDREN_REFS" -ge 1 ]; then
  echo "✓ MODULE MENU CONTRACT IS RECURSIVE"
else
  echo "⚠ MODULE MENU CONTRACT NOT RECURSIVE"
  SUCCESS=0
fi

if [ "$REGISTRY_REFS" -ge 1 ] &&
   [ "$PROJECTION_REFS" -ge 1 ]; then
  echo "✓ NAVIGATION SERVICE REMAINS CANONICAL PROJECTION"
else
  echo "⚠ NAVIGATION AUTHORITY DRIFT"
  SUCCESS=0
fi

if [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ]; then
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
  echo "✓ PATCH001.05A SUCCESS"
else
  echo "⚠ PATCH001.05A FAILED"
fi

echo
echo "RECURSIVE CONTRACT : PRESENT"
echo "CURRENT PROJECTION : FIRST LEVEL"
echo "TARGET PROJECTION  : RECURSIVE"
echo "SOURCE MUTATION    : MUST REMAIN NONE"
echo "SIDEBAR AUTHORITY  : PROJECTION ONLY"
echo "ROUTER AUTHORITY   : UNCHANGED"
echo "THEME AUTHORITY    : UNCHANGED"

echo
echo "Logs:"
echo "$LOG_DIR"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH001.05B — RECURSIVE NAVIGATION SERVICE IMPLEMENTATION"

echo
echo "========================================"
echo " PATCH001.05A SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
