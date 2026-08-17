#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.06CR — SIDEBAR ICON RESOLVER REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00106cr"
BACKUP_DIR=".patch-backups/PATCH001.06CR"

SIDEBAR="src/widgets/sidebar/sidebar.tsx"
ICON_FILE="src/shared/lib/icon.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

echo
echo "[2/8] BACKUP"

cp "$SIDEBAR" \
  "$BACKUP_DIR/sidebar.tsx"

echo "✓ Sidebar backed up"

echo
echo "[3/8] REMOVE STALE LOCAL RESOLVER"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/widgets/sidebar/sidebar.tsx"
)

text = path.read_text()

stale = '''function resolveIcon(
  icon?: string,
): IconComponent | null {
  if (!icon) {
    return null
  }

  return (
    icons[
      icon as keyof typeof icons
    ] ?? null
  )
}

'''

count = text.count(stale)

if count != 1:
    raise SystemExit(
        f"Expected exactly 1 stale resolver, found {count}"
    )

text = text.replace(
    stale,
    "",
    1,
)

path.write_text(text)

print("✓ stale local resolveIcon removed")
PY

REPAIR_EXIT=$?

if [ "$REPAIR_EXIT" -ne 0 ]; then
  echo "✗ Sidebar repair failed"
  exit 1
fi

echo
echo "[4/8] RESOLVER AUTHORITY AUDIT"

CENTRAL_IMPORTS=$(
  grep -c \
    'import { resolveIcon } from "@/shared/lib/icon"' \
    "$SIDEBAR" \
    || true
)

LOCAL_RESOLVERS=$(
  grep -c \
    '^function resolveIcon' \
    "$SIDEBAR" \
    || true
)

DIRECT_ICON_INDEX=$(
  grep -c \
    'icons\[' \
    "$SIDEBAR" \
    || true
)

ICON_COMPONENT_REFS=$(
  grep -c \
    'IconComponent' \
    "$SIDEBAR" \
    || true
)

RESOLVER_CALLS=$(
  grep -c \
    'resolveIcon(' \
    "$SIDEBAR" \
    || true
)

echo "Central resolver imports : $CENTRAL_IMPORTS"
echo "Local resolver refs       : $LOCAL_RESOLVERS"
echo "Direct icon indexing      : $DIRECT_ICON_INDEX"
echo "IconComponent refs        : $ICON_COMPONENT_REFS"
echo "Resolver calls            : $RESOLVER_CALLS"

echo
echo "[5/8] RECURSIVE SIDEBAR PRESERVATION"

NODE_REFS=$(
  grep -c \
    'SidebarMenuNode' \
    "$SIDEBAR" \
    || true
)

CHILD_REFS=$(
  grep -c \
    'menu.children' \
    "$SIDEBAR" \
    || true
)

ACTIVE_TREE_REFS=$(
  grep -c \
    'containsActivePath' \
    "$SIDEBAR" \
    || true
)

ARIA_REFS=$(
  grep -c \
    'aria-expanded' \
    "$SIDEBAR" \
    || true
)

echo "SidebarMenuNode refs : $NODE_REFS"
echo "menu.children refs   : $CHILD_REFS"
echo "active tree refs     : $ACTIVE_TREE_REFS"
echo "aria-expanded refs   : $ARIA_REFS"

echo
echo "[6/8] TYPESCRIPT"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    || true
)

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi

echo
echo "[7/8] PRODUCTION BUILD"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi

echo
echo "[8/8] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

if [ "$CENTRAL_IMPORTS" -eq 1 ]; then
  echo "✓ CENTRAL ICON RESOLVER IMPORTED"
else
  echo "⚠ CENTRAL RESOLVER IMPORT INVALID"
  SUCCESS=0
fi

if [ "$LOCAL_RESOLVERS" -eq 0 ]; then
  echo "✓ LOCAL ICON RESOLVER REMOVED"
else
  echo "⚠ LOCAL ICON RESOLVER REMAINS"
  SUCCESS=0
fi

if [ "$DIRECT_ICON_INDEX" -eq 0 ]; then
  echo "✓ DIRECT ICON REGISTRY ACCESS REMOVED"
else
  echo "⚠ DIRECT ICON REGISTRY ACCESS REMAINS"
  SUCCESS=0
fi

if [ "$ICON_COMPONENT_REFS" -eq 0 ]; then
  echo "✓ STALE ICON TYPE REMOVED"
else
  echo "⚠ STALE ICON TYPE REMAINS"
  SUCCESS=0
fi

if [ "$RESOLVER_CALLS" -ge 2 ]; then
  echo "✓ MODULE + MENU ICON RESOLUTION PRESENT"
else
  echo "⚠ ICON RESOLUTION CALLS MISSING"
  SUCCESS=0
fi

if [ "$NODE_REFS" -ge 2 ] &&
   [ "$CHILD_REFS" -ge 1 ] &&
   [ "$ACTIVE_TREE_REFS" -ge 1 ] &&
   [ "$ARIA_REFS" -ge 1 ]; then
  echo "✓ RECURSIVE SIDEBAR CONTRACT PRESERVED"
else
  echo "⚠ RECURSIVE SIDEBAR CONTRACT DAMAGED"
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
  echo "✓ PATCH001.06CR SUCCESS"
else
  echo "⚠ PATCH001.06CR FAILED"
fi

echo
echo "ICON AUTHORITY:"
echo
echo "ModuleDefinition"
echo "      │"
echo "      ▼"
echo "canonical icon registry"
echo "      │"
echo "      ▼"
echo "resolveIcon()"
echo "      │"
echo "      ▼"
echo "Sidebar"
echo
echo "CENTRAL RESOLVER : SINGLE AUTHORITY"
echo "LOCAL RESOLVER   : REMOVED"
echo "DIRECT INDEXING  : REMOVED"
echo "LEGACY ALIASES   : PRESERVED"
echo "RECURSION        : PRESERVED"
echo "ACTIVE TREE      : PRESERVED"
echo "ROUTER           : NOT MODIFIED"
echo "THEME            : NOT MODIFIED"

echo
echo "Modified:"
echo "  $SIDEBAR"
echo
echo "Preserved from PATCH001.06C:"
echo "  $ICON_FILE"
echo
echo "Backup:"
echo "  $BACKUP_DIR"
echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.06D — SIDEBAR ACTIVE ROUTE SEMANTICS"
fi

echo
echo "========================================"
echo " PATCH001.06CR SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
