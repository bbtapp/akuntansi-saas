#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.07DR — THEME SWITCHER HEADER REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00107dr"
BACKUP_DIR=".patch-backups/PATCH001.07DR"

HEADER="src/widgets/header/header.tsx"
SWITCHER="src/shared/ui/molecules/ThemeSwitcher/ThemeSwitcher.tsx"
STATUSBAR="src/widgets/statusbar/StatusBarHost.tsx"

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

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
  exit 1
fi

echo
echo "[2/8] BACKUP"

cp "$HEADER" \
  "$BACKUP_DIR/header.tsx"

echo "✓ Header backed up"

echo
echo "[3/8] REPAIR HEADER"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/widgets/header/header.tsx"
)

text = path.read_text()

# Remove Moon from lucide import.
text = text.replace(
    "  Moon,\n",
    "",
)

# Replace direct theme hook import.
old_import = '''import {
  useTheme,
} from "@/shared/theme"
'''

new_import = '''import {
  ThemeSwitcher,
} from "@/shared/ui/molecules/ThemeSwitcher"
'''

if old_import in text:
    text = text.replace(
        old_import,
        new_import,
    )
elif (
    "@/shared/ui/molecules/ThemeSwitcher"
    not in text
):
    raise SystemExit(
        "Theme import pattern not found"
    )

# Remove direct useTheme state.
old_hook = '''  const {
    mode,
    toggle,
  } = useTheme()

'''

if old_hook in text:
    text = text.replace(
        old_hook,
        "",
    )

# Replace old header button.
old_button = '''        <Button
          variant="ghost"
          size="icon"
          className="shrink-0"
          onClick={toggle}
          aria-label={`Switch to ${
            mode === "light"
              ? "dark"
              : "light"
          } theme`}
        >
          <Moon size={18} />
        </Button>
'''

new_button = '''        <ThemeSwitcher />
'''

if old_button in text:
    text = text.replace(
        old_button,
        new_button,
    )
elif "<ThemeSwitcher" not in text:
    raise SystemExit(
        "Header theme button pattern not found"
    )

path.write_text(text)
PY

PY_EXIT=$?

if [ "$PY_EXIT" -ne 0 ]; then
  echo "✗ Header repair failed"
  exit 1
fi

echo "✓ Header migrated to canonical ThemeSwitcher"

echo
echo "[4/8] HEADER SOURCE AUDIT"

grep -n -E \
  'ThemeSwitcher|useTheme|Moon|onClick=\{toggle\}|mode ===' \
  "$HEADER" \
  || true

HEADER_SWITCHER_IMPORTS=$(
  grep -c \
    'shared/ui/molecules/ThemeSwitcher' \
    "$HEADER" \
    || true
)

HEADER_SWITCHER_USAGE=$(
  grep -c \
    '<ThemeSwitcher' \
    "$HEADER" \
    || true
)

HEADER_USE_THEME=$(
  grep -c \
    'useTheme' \
    "$HEADER" \
    || true
)

HEADER_MOON=$(
  grep -c \
    '\bMoon\b' \
    "$HEADER" \
    || true
)

HEADER_TOGGLE=$(
  grep -c \
    'onClick={toggle}' \
    "$HEADER" \
    || true
)

echo
echo "Switcher imports : $HEADER_SWITCHER_IMPORTS"
echo "Switcher usage   : $HEADER_SWITCHER_USAGE"
echo "Direct useTheme  : $HEADER_USE_THEME"
echo "Direct Moon refs : $HEADER_MOON"
echo "Direct toggle    : $HEADER_TOGGLE"

echo
echo "[5/8] CROSS-CONSUMER AUTHORITY AUDIT"

SWITCHER_HOOK_REFS=$(
  grep -c \
    'useTheme' \
    "$SWITCHER" \
    || true
)

STATUS_USE_THEME=$(
  grep -c \
    'useTheme' \
    "$STATUSBAR" \
    || true
)

STATUS_SWITCHER_USAGE=$(
  grep -c \
    '<ThemeSwitcher' \
    "$STATUSBAR" \
    || true
)

echo "Switcher useTheme refs : $SWITCHER_HOOK_REFS"
echo "Header direct hooks    : $HEADER_USE_THEME"
echo "Status direct hooks    : $STATUS_USE_THEME"
echo "Header switcher usage  : $HEADER_SWITCHER_USAGE"
echo "Status switcher usage  : $STATUS_SWITCHER_USAGE"

echo
echo "[6/8] TYPESCRIPT"

npx tsc --noEmit > "$LOG_DIR/tsc.log" 2>&1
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

npm run build > "$LOG_DIR/build.log" 2>&1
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

if [ "$HEADER_SWITCHER_IMPORTS" -ge 1 ]; then
  echo "✓ HEADER IMPORTS CANONICAL SWITCHER"
else
  echo "⚠ HEADER SWITCHER IMPORT MISSING"
  SUCCESS=0
fi

if [ "$HEADER_SWITCHER_USAGE" -ge 1 ]; then
  echo "✓ HEADER USES CANONICAL SWITCHER"
else
  echo "⚠ HEADER SWITCHER USAGE MISSING"
  SUCCESS=0
fi

if [ "$HEADER_USE_THEME" -eq 0 ]; then
  echo "✓ HEADER DIRECT THEME HOOK REMOVED"
else
  echo "⚠ HEADER STILL USES THEME HOOK"
  SUCCESS=0
fi

if [ "$HEADER_MOON" -eq 0 ]; then
  echo "✓ HEADER DIRECT THEME ICON REMOVED"
else
  echo "⚠ HEADER STILL OWNS THEME ICON"
  SUCCESS=0
fi

if [ "$HEADER_TOGGLE" -eq 0 ]; then
  echo "✓ HEADER DIRECT TOGGLE REMOVED"
else
  echo "⚠ HEADER STILL OWNS TOGGLE"
  SUCCESS=0
fi

if [ "$SWITCHER_HOOK_REFS" -ge 1 ]; then
  echo "✓ THEME SWITCHER CONSUMES CANONICAL THEME"
else
  echo "⚠ THEME SWITCHER AUTHORITY MISSING"
  SUCCESS=0
fi

if [ "$STATUS_USE_THEME" -eq 0 ]; then
  echo "✓ STATUSBAR DIRECT THEME HOOK REMOVED"
else
  echo "⚠ STATUSBAR STILL USES THEME DIRECTLY"
  SUCCESS=0
fi

if [ "$STATUS_SWITCHER_USAGE" -ge 1 ]; then
  echo "✓ STATUSBAR USES CANONICAL SWITCHER"
else
  echo "⚠ STATUSBAR SWITCHER MISSING"
  SUCCESS=0
fi

if [ "$TSC_EXIT" -eq 0 ]; then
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

if [ "$SUCCESS" -eq 1 ]; then

  echo "========================================"
  echo "✓ PATCH001.07DR SUCCESS"

else

  echo "========================================"
  echo "⚠ PATCH001.07DR FAILED"

fi

echo
echo "THEME UI AUTHORITY:"
echo
echo "ThemeProvider"
echo "      │"
echo "      ▼"
echo "ThemeContext"
echo "      │"
echo "      ▼"
echo "ThemeSwitcher"
echo "      │"
echo "      ├── Header"
echo "      │"
echo "      └── StatusBar"
echo "      │"
echo "      ▼"
echo "useTheme()"
echo "      │"
echo "      ▼"
echo "ThemeService"

echo
echo "HEADER DIRECT THEME STATE : REMOVED"
echo "STATUS DIRECT THEME STATE : REMOVED"
echo "SWITCHER STATE SOURCE     : CANONICAL"
echo "THEME PROVIDER            : NOT MODIFIED"
echo "THEME SERVICE             : NOT MODIFIED"
echo "SIDEBAR                   : NOT MODIFIED"
echo "ROUTER                    : NOT MODIFIED"

echo
echo "Modified:"
echo "  $HEADER"

echo
echo "Preserved from PATCH001.07D:"
echo "  src/shared/ui/molecules/ThemeSwitcher/ThemeSwitcher.tsx"
echo "  src/shared/ui/molecules/ThemeSwitcher/ThemeSwitcher.types.ts"
echo "  src/widgets/statusbar/StatusBarHost.tsx"

echo
echo "Backup:"
echo "  $BACKUP_DIR"

echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.07E — THEME SWITCHER RUNTIME + ACCESSIBILITY CONTRACT"
fi

echo
echo "========================================"
echo " PATCH001.07DR SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
