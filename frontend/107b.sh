#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.07B — SIDEBAR SEMANTIC THEME TOKEN MIGRATION"
echo "========================================"

LOG_DIR="/tmp/patch00107b"
BACKUP_DIR=".patch-backups/PATCH001.07B"
SIDEBAR="src/widgets/sidebar/sidebar.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$BACKUP_DIR"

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

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"

  echo
  echo "========================================"
  echo "⚠ PATCH001.07B ABORTED"
  echo " BASELINE TYPESCRIPT NOT CLEAN"
  echo "========================================"

  exit 1
fi

echo
echo "[2/9] BACKUP"

cp \
  "$SIDEBAR" \
  "$BACKUP_DIR/sidebar.tsx"

echo "✓ Sidebar backed up"

echo
echo "[3/9] MIGRATE SIDEBAR TO SEMANTIC TOKENS"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/widgets/sidebar/sidebar.tsx"
)

text = path.read_text()

replacements = {
    (
        '"border-l-4 border-cyan-400 bg-blue-600 '
        'font-semibold text-white shadow-md"'
    ): (
        '"border-l-4 border-sidebar-primary '
        'bg-sidebar-primary font-semibold '
        'text-sidebar-primary-foreground shadow-md"'
    ),

    (
        '"text-slate-300 hover:bg-slate-800 '
        'hover:text-white"'
    ): (
        '"text-sidebar-foreground/80 '
        'hover:bg-sidebar-accent '
        'hover:text-sidebar-accent-foreground"'
    ),

    (
        '"bg-slate-800 font-semibold text-white"'
    ): (
        '"bg-sidebar-accent font-semibold '
        'text-sidebar-accent-foreground"'
    ),

    (
        'className="flex h-full w-72 flex-col '
        'border-r border-slate-800 bg-slate-900 '
        'text-white"'
    ): (
        'className="flex h-full w-72 flex-col '
        'border-r border-sidebar-border '
        'bg-sidebar text-sidebar-foreground"'
    ),

    (
        'className="border-b border-slate-800 '
        'bg-slate-950 px-6 py-7"'
    ): (
        'className="border-b border-sidebar-border '
        'bg-sidebar px-6 py-7"'
    ),

    (
        'className="mt-1 text-xs uppercase '
        'tracking-[0.2em] text-slate-500"'
    ): (
        'className="mt-1 text-xs uppercase '
        'tracking-[0.2em] '
        'text-sidebar-foreground/60"'
    ),

    (
        'className="mb-3 flex items-center gap-2 '
        'px-3 text-[11px] font-bold uppercase '
        'tracking-[0.18em] text-slate-500"'
    ): (
        'className="mb-3 flex items-center gap-2 '
        'px-3 text-[11px] font-bold uppercase '
        'tracking-[0.18em] '
        'text-sidebar-foreground/60"'
    ),

    (
        'className="border-t border-slate-800 '
        'bg-slate-950 px-6 py-5 text-xs '
        'text-slate-500"'
    ): (
        'className="border-t border-sidebar-border '
        'bg-sidebar px-6 py-5 text-xs '
        'text-sidebar-foreground/60"'
    ),
}

missing = []

for old, new in replacements.items():
    if old not in text:
        missing.append(old)
        continue

    text = text.replace(old, new)

if missing:
    print(
        "ERROR: expected Sidebar source "
        "patterns were not found:"
    )

    for item in missing:
        print("---")
        print(item)

    raise SystemExit(1)

path.write_text(text)
PY

MIGRATE_EXIT=$?

if [ "$MIGRATE_EXIT" -ne 0 ]; then
  echo
  echo "⚠ semantic migration failed"
  echo "restoring Sidebar backup"

  cp \
    "$BACKUP_DIR/sidebar.tsx" \
    "$SIDEBAR"

  exit 1
fi

echo "✓ Sidebar semantic tokens installed"

echo
echo "[4/9] HARDCODED COLOR AUDIT"

HARDCODED_REFS=$(
  grep -c -E \
    'slate-|blue-|cyan-' \
    "$SIDEBAR" \
    || true
)

echo "Hardcoded visual refs : $HARDCODED_REFS"

grep -n -E \
  'slate-|blue-|cyan-' \
  "$SIDEBAR" \
  || true

echo
echo "[5/9] SEMANTIC TOKEN AUDIT"

SIDEBAR_BASE_REFS=$(
  grep -c \
    'bg-sidebar' \
    "$SIDEBAR" \
    || true
)

SIDEBAR_FOREGROUND_REFS=$(
  grep -c \
    'sidebar-foreground' \
    "$SIDEBAR" \
    || true
)

SIDEBAR_BORDER_REFS=$(
  grep -c \
    'sidebar-border' \
    "$SIDEBAR" \
    || true
)

SIDEBAR_PRIMARY_REFS=$(
  grep -c \
    'sidebar-primary' \
    "$SIDEBAR" \
    || true
)

SIDEBAR_ACCENT_REFS=$(
  grep -c \
    'sidebar-accent' \
    "$SIDEBAR" \
    || true
)

echo "Sidebar base refs       : $SIDEBAR_BASE_REFS"
echo "Sidebar foreground refs : $SIDEBAR_FOREGROUND_REFS"
echo "Sidebar border refs     : $SIDEBAR_BORDER_REFS"
echo "Sidebar primary refs    : $SIDEBAR_PRIMARY_REFS"
echo "Sidebar accent refs     : $SIDEBAR_ACCENT_REFS"

echo
echo "[6/9] BEHAVIOR PRESERVATION AUDIT"

RECURSIVE_REFS=$(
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

ACTIVE_REFS=$(
  grep -c \
    'isNavigationPathActive' \
    "$SIDEBAR" \
    || true
)

ICON_REFS=$(
  grep -c \
    'resolveIcon' \
    "$SIDEBAR" \
    || true
)

ARIA_EXPANDED_REFS=$(
  grep -c \
    'aria-expanded' \
    "$SIDEBAR" \
    || true
)

ARIA_CURRENT_REFS=$(
  grep -c \
    'aria-current' \
    "$SIDEBAR" \
    || true
)

echo "Recursive renderer refs : $RECURSIVE_REFS"
echo "menu.children refs       : $CHILD_REFS"
echo "Route semantics refs     : $ACTIVE_REFS"
echo "Icon resolver refs       : $ICON_REFS"
echo "aria-expanded refs       : $ARIA_EXPANDED_REFS"
echo "aria-current refs        : $ARIA_CURRENT_REFS"

echo
echo "[7/9] TYPESCRIPT"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TS_ERRORS=$(
  grep -c \
    'error TS[0-9]' \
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

PASS=1

if [ "$HARDCODED_REFS" -eq 0 ]; then
  echo "✓ SIDEBAR HARDCODED COLORS REMOVED"
else
  echo "⚠ SIDEBAR HARDCODED COLORS REMAIN"
  PASS=0
fi

if \
  [ "$SIDEBAR_BASE_REFS" -gt 0 ] && \
  [ "$SIDEBAR_FOREGROUND_REFS" -gt 0 ] && \
  [ "$SIDEBAR_BORDER_REFS" -gt 0 ] && \
  [ "$SIDEBAR_PRIMARY_REFS" -gt 0 ] && \
  [ "$SIDEBAR_ACCENT_REFS" -gt 0 ]
then
  echo "✓ SEMANTIC SIDEBAR TOKENS PRESENT"
else
  echo "⚠ SEMANTIC SIDEBAR TOKENS INCOMPLETE"
  PASS=0
fi

if \
  [ "$RECURSIVE_REFS" -gt 0 ] && \
  [ "$CHILD_REFS" -gt 0 ]
then
  echo "✓ RECURSIVE MENU CONTRACT PRESERVED"
else
  echo "⚠ RECURSIVE MENU CONTRACT LOST"
  PASS=0
fi

if [ "$ACTIVE_REFS" -gt 0 ]; then
  echo "✓ ACTIVE ROUTE SEMANTICS PRESERVED"
else
  echo "⚠ ACTIVE ROUTE SEMANTICS LOST"
  PASS=0
fi

if [ "$ICON_REFS" -gt 0 ]; then
  echo "✓ CENTRAL ICON RESOLUTION PRESERVED"
else
  echo "⚠ CENTRAL ICON RESOLUTION LOST"
  PASS=0
fi

if \
  [ "$ARIA_EXPANDED_REFS" -gt 0 ] && \
  [ "$ARIA_CURRENT_REFS" -gt 0 ]
then
  echo "✓ SIDEBAR ACCESSIBILITY CONTRACT PRESERVED"
else
  echo "⚠ SIDEBAR ACCESSIBILITY CONTRACT LOST"
  PASS=0
fi

if [ "$TSC_EXIT" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  PASS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  PASS=0
fi

echo

if [ "$PASS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH001.07B SUCCESS"
else
  echo "========================================"
  echo "⚠ PATCH001.07B FAILED"
fi

echo
echo "SIDEBAR THEME AUTHORITY:"
echo
echo "ThemeProvider"
echo "      │"
echo "      ▼"
echo "ThemeService"
echo "      │"
echo "      ▼"
echo "html.dark / data-theme"
echo "      │"
echo "      ▼"
echo "CSS semantic variables"
echo "      │"
echo "      ▼"
echo "Tailwind sidebar tokens"
echo "      │"
echo "      ▼"
echo "Sidebar"
echo
echo "LIGHT MODE       : CSS TOKEN DRIVEN"
echo "DARK MODE        : CSS TOKEN DRIVEN"
echo "ACTIVE ITEM      : sidebar-primary"
echo "HOVER / PARENT   : sidebar-accent"
echo "TEXT             : sidebar-foreground"
echo "BORDER           : sidebar-border"
echo
echo "RECURSION        : PRESERVED"
echo "ACTIVE ROUTE     : PRESERVED"
echo "ICON AUTHORITY   : PRESERVED"
echo "MODULE REGISTRY  : NOT MODIFIED"
echo "NAVIGATION GRAPH : NOT MODIFIED"
echo "ROUTER           : NOT MODIFIED"
echo "THEME PROVIDER   : NOT MODIFIED"
echo "THEME SERVICE    : NOT MODIFIED"
echo
echo "Modified:"
echo "  $SIDEBAR"
echo
echo "Backup:"
echo "  $BACKUP_DIR"
echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$PASS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.07C — SIDEBAR THEME RUNTIME SEMANTICS"
fi

echo
echo "========================================"
echo " PATCH001.07B SELESAI"
echo "========================================"

if [ "$PASS" -ne 1 ]; then
  exit 1
fi
