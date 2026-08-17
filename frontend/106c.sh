#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.06C — SIDEBAR ICON REGISTRY NORMALIZATION"
echo "========================================"

LOG_DIR="/tmp/patch00106c"
BACKUP_DIR=".patch-backups/PATCH001.06C"

ICON_FILE="src/shared/lib/icon.tsx"
SIDEBAR="src/widgets/sidebar/sidebar.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
fi


echo
echo "[2/9] BACKUP"

cp "$ICON_FILE" \
  "$BACKUP_DIR/icon.tsx"

cp "$SIDEBAR" \
  "$BACKUP_DIR/sidebar.tsx"

echo "✓ icon registry + Sidebar backed up"


echo
echo "[3/9] INSTALL CANONICAL ICON REGISTRY"

cat > "$ICON_FILE" <<'TS'
import {
  BadgeDollarSign,
  BarChart3,
  BookOpen,
  Boxes,
  Calculator,
  ChartColumn,
  Contact,
  Factory,
  FolderTree,
  Home,
  LayoutDashboard,
  Monitor,
  Package,
  Settings,
  ShoppingBag,
  ShoppingCart,
  Users,
  Wallet,
  Warehouse,
  type LucideIcon,
} from "lucide-react"

/**
 * Canonical navigation icon registry.
 *
 * Canonical module definitions use Lucide-style
 * PascalCase identifiers.
 *
 * Legacy aliases remain temporarily available for
 * existing consumers while canonical navigation
 * migrates to one vocabulary.
 */
export const icons = {
  BarChart3,
  Calculator,
  Contact,
  Factory,
  FolderTree,
  LayoutDashboard,
  Monitor,
  Package,
  Settings,
  ShoppingBag,
  ShoppingCart,
  Users,
  Wallet,
  Warehouse,

  // Legacy compatibility aliases.
  home: Home,
  boxes: Boxes,
  "shopping-cart": ShoppingCart,
  "book-open": BookOpen,
  "chart-column": ChartColumn,
  settings: Settings,
  "badge-dollar-sign": BadgeDollarSign,
} satisfies Record<string, LucideIcon>

export type IconKey =
  keyof typeof icons

export function resolveIcon(
  icon?: string,
): LucideIcon | null {
  if (!icon) {
    return null
  }

  return (
    icons[
      icon as IconKey
    ] ?? null
  )
}
TS

echo "✓ canonical icon registry installed"


echo
echo "[4/9] CONNECT SIDEBAR TO CENTRAL RESOLVER"

python3 <<'PY'
from pathlib import Path
import re

path = Path(
    "src/widgets/sidebar/sidebar.tsx"
)

text = path.read_text()

# Replace registry import with canonical resolver.
text = re.sub(
    r'import\s*\{\s*icons\s*\}\s*from\s*'
    r'"@/shared/lib/icon"',
    'import { resolveIcon } from "@/shared/lib/icon"',
    text,
)

# Remove the old local icon component type if it is
# derived from typeof icons.
text = re.sub(
    r'\ntype\s+\w+\s*=\s*\n?'
    r'\s*\(typeof icons\)'
    r'\[keyof typeof icons\]\s*\n?',
    '\n',
    text,
)

# Remove local resolveIcon implementation.
text = re.sub(
    r'\nfunction resolveIcon\(\s*'
    r'icon\??:\s*string,\s*'
    r'\)\s*\{.*?\n\}',
    '\n',
    text,
    flags=re.S,
)

path.write_text(text)
PY

echo "✓ Sidebar uses central resolveIcon"


echo
echo "[5/9] ICON CONTRACT AUDIT"

CANONICAL_ICONS=(
  BarChart3
  Calculator
  Contact
  Factory
  FolderTree
  LayoutDashboard
  Monitor
  Package
  Settings
  ShoppingBag
  ShoppingCart
  Users
  Wallet
  Warehouse
)

MISSING=0

for icon in "${CANONICAL_ICONS[@]}"; do
  COUNT=$(
    grep -c \
      -E "^[[:space:]]*$icon," \
      "$ICON_FILE" \
      || true
  )

  printf "%-18s : %s\n" \
    "$icon" "$COUNT"

  if [ "$COUNT" -lt 1 ]; then
    MISSING=$((MISSING + 1))
  fi
done

echo
echo "Missing canonical icons : $MISSING"


echo
echo "[6/9] SIDEBAR RESOLUTION AUDIT"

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

echo "Central resolver imports : $CENTRAL_IMPORTS"
echo "Local resolver refs       : $LOCAL_RESOLVERS"
echo "Direct icon indexing      : $DIRECT_ICON_INDEX"


echo
echo "[7/9] TYPESCRIPT"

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
echo "[8/9] PRODUCTION BUILD"

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi


echo
echo "[9/9] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

if [ "$MISSING" -eq 0 ]; then
  echo "✓ 14 CANONICAL ICONS REGISTERED"
else
  echo "⚠ CANONICAL ICON REGISTRY INCOMPLETE"
  SUCCESS=0
fi

if [ "$CENTRAL_IMPORTS" -ge 1 ]; then
  echo "✓ SIDEBAR USES CENTRAL ICON RESOLVER"
else
  echo "⚠ SIDEBAR CENTRAL RESOLVER MISSING"
  SUCCESS=0
fi

if [ "$LOCAL_RESOLVERS" -eq 0 ]; then
  echo "✓ SIDEBAR LOCAL RESOLVER REMOVED"
else
  echo "⚠ SIDEBAR STILL OWNS ICON RESOLUTION"
  SUCCESS=0
fi

if [ "$DIRECT_ICON_INDEX" -eq 0 ]; then
  echo "✓ SIDEBAR DIRECT REGISTRY ACCESS REMOVED"
else
  echo "⚠ SIDEBAR STILL INDEXES ICON REGISTRY"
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
  echo "✓ PATCH001.06C SUCCESS"
else
  echo "⚠ PATCH001.06C FAILED"
fi

echo
echo "ICON AUTHORITY:"
echo
echo "ModuleDefinition"
echo "      │"
echo "      │ icon key"
echo "      ▼"
echo "canonical icon registry"
echo "      │"
echo "      ▼"
echo "resolveIcon()"
echo "      │"
echo "      ▼"
echo "Sidebar"
echo
echo "CANONICAL ICONS : 14"
echo "LEGACY ALIASES  : PRESERVED"
echo "UNKNOWN ICON    : SAFE NULL"
echo "SIDEBAR LOOKUP  : CENTRALIZED"
echo "MODULE REGISTRY : NOT MODIFIED"
echo "NAVIGATION      : NOT MODIFIED"
echo "ROUTER          : NOT MODIFIED"
echo "THEME           : NOT MODIFIED"
echo
echo "Modified:"
echo "  $ICON_FILE"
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
  echo "PATCH001.06D — SIDEBAR ACTIVE ROUTE SEMANTICS"
fi

echo
echo "========================================"
echo " PATCH001.06C SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
