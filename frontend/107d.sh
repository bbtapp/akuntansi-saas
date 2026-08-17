#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.07D — CANONICAL THEME SWITCHER INTEGRATION"
echo "========================================"

LOG_DIR="/tmp/patch00107d"
BACKUP_DIR=".patch-backups/PATCH001.07D"

SWITCHER_DIR="src/shared/ui/molecules/ThemeSwitcher"
SWITCHER="$SWITCHER_DIR/ThemeSwitcher.tsx"
TYPES="$SWITCHER_DIR/ThemeSwitcher.types.ts"

HEADER="src/widgets/header/header.tsx"
STATUSBAR="src/widgets/statusbar/StatusBarHost.tsx"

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
  exit 1
fi

echo
echo "[2/9] BACKUP"

cp "$SWITCHER" \
  "$BACKUP_DIR/ThemeSwitcher.tsx"

cp "$TYPES" \
  "$BACKUP_DIR/ThemeSwitcher.types.ts"

cp "$HEADER" \
  "$BACKUP_DIR/header.tsx"

cp "$STATUSBAR" \
  "$BACKUP_DIR/StatusBarHost.tsx"

echo "✓ ThemeSwitcher + consumers backed up"

echo
echo "[3/9] INSTALL CANONICAL THEME SWITCHER"

cat > "$TYPES" <<'EOF'
import type {
  ButtonHTMLAttributes,
} from "react"

export type ThemeSwitcherVariant =
  | "icon"
  | "label"

export interface ThemeSwitcherProps
  extends Omit<
    ButtonHTMLAttributes<HTMLButtonElement>,
    "children"
  > {
  variant?: ThemeSwitcherVariant
}
EOF

cat > "$SWITCHER" <<'EOF'
import {
  Moon,
  Sun,
} from "lucide-react"

import {
  Button,
} from "@/components/ui/button"

import {
  useTheme,
} from "@/shared/theme"

import type {
  ThemeSwitcherProps,
} from "./ThemeSwitcher.types"

export function ThemeSwitcher({
  variant = "icon",
  className,
  ...props
}: ThemeSwitcherProps) {
  const {
    mode,
    toggle,
  } = useTheme()

  const nextMode =
    mode === "light"
      ? "dark"
      : "light"

  const label =
    mode === "light"
      ? "Light Theme"
      : "Dark Theme"

  const Icon =
    mode === "light"
      ? Moon
      : Sun

  if (variant === "label") {
    return (
      <button
        type="button"
        onClick={toggle}
        className={[
          "shrink-0 rounded px-2 py-1.5 transition-colors hover:bg-muted",
          className,
        ]
          .filter(Boolean)
          .join(" ")}
        aria-label={`Switch to ${nextMode} theme`}
        {...props}
      >
        {label}
      </button>
    )
  }

  return (
    <Button
      type="button"
      variant="ghost"
      size="icon"
      onClick={toggle}
      className={[
        "shrink-0",
        className,
      ]
        .filter(Boolean)
        .join(" ")}
      aria-label={`Switch to ${nextMode} theme`}
      {...props}
    >
      <Icon size={18} />
    </Button>
  )
}
EOF

echo "✓ canonical ThemeSwitcher installed"

echo
echo "[4/9] CONNECT HEADER"

python3 <<'PY'
from pathlib import Path

path = Path("src/widgets/header/header.tsx")
text = path.read_text()

text = text.replace(
'''  Moon,
''',
'''',
)

text = text.replace(
'''import {
  useTheme,
} from "@/shared/theme"

''',
'''import {
  ThemeSwitcher,
} from "@/shared/ui/molecules/ThemeSwitcher"

''',
)

text = text.replace(
'''  const {
    mode,
    toggle,
  } = useTheme()

''',
'''',
)

old = '''        <Button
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

new = '''        <ThemeSwitcher />
'''

if old not in text:
    raise SystemExit(
        "Header theme control pattern not found"
    )

text = text.replace(old, new)

path.write_text(text)
PY

echo "✓ Header uses canonical ThemeSwitcher"

echo
echo "[5/9] CONNECT STATUSBAR"

cat > "$STATUSBAR" <<'EOF'
import {
  ThemeSwitcher,
} from "@/shared/ui/molecules/ThemeSwitcher"

export function StatusBarHost() {
  return (
    <footer className="flex h-9 shrink-0 items-center justify-between gap-4 border-t border-border bg-background px-4 text-xs leading-none text-foreground lg:px-6">

      <span className="truncate">
        Workspace : Default
      </span>

      <span className="hidden sm:inline">
        Ready
      </span>

      <ThemeSwitcher
        variant="label"
      />

      <span className="shrink-0">
        v0.1.0
      </span>

    </footer>
  )
}
EOF

echo "✓ StatusBar uses canonical ThemeSwitcher"

echo
echo "[6/9] AUTHORITY AUDIT"

SWITCHER_HOOK_REFS=$(
  grep -c \
    'useTheme' \
    "$SWITCHER" \
    || true
)

HEADER_THEME_HOOKS=$(
  grep -c \
    'useTheme' \
    "$HEADER" \
    || true
)

STATUS_THEME_HOOKS=$(
  grep -c \
    'useTheme' \
    "$STATUSBAR" \
    || true
)

HEADER_SWITCHERS=$(
  grep -c \
    'ThemeSwitcher' \
    "$HEADER" \
    || true
)

STATUS_SWITCHERS=$(
  grep -c \
    'ThemeSwitcher' \
    "$STATUSBAR" \
    || true
)

echo "Switcher useTheme refs : $SWITCHER_HOOK_REFS"
echo "Header direct hooks    : $HEADER_THEME_HOOKS"
echo "Status direct hooks    : $STATUS_THEME_HOOKS"
echo "Header switcher refs   : $HEADER_SWITCHERS"
echo "Status switcher refs   : $STATUS_SWITCHERS"

echo
echo "[7/9] TYPESCRIPT"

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
echo "[8/9] PRODUCTION BUILD"

npm run build > "$LOG_DIR/build.log" 2>&1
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

if [ "$SWITCHER_HOOK_REFS" -ge 1 ]; then
  echo "✓ THEME SWITCHER OWNS UI THEME CONSUMPTION"
else
  echo "⚠ THEME SWITCHER DOES NOT CONSUME THEME"
  SUCCESS=0
fi

if [ "$HEADER_THEME_HOOKS" -eq 0 ]; then
  echo "✓ HEADER DIRECT THEME AUTHORITY REMOVED"
else
  echo "⚠ HEADER STILL CONSUMES THEME DIRECTLY"
  SUCCESS=0
fi

if [ "$STATUS_THEME_HOOKS" -eq 0 ]; then
  echo "✓ STATUSBAR DIRECT THEME AUTHORITY REMOVED"
else
  echo "⚠ STATUSBAR STILL CONSUMES THEME DIRECTLY"
  SUCCESS=0
fi

if [ "$HEADER_SWITCHERS" -ge 1 ]; then
  echo "✓ HEADER USES CANONICAL SWITCHER"
else
  echo "⚠ HEADER SWITCHER MISSING"
  SUCCESS=0
fi

if [ "$STATUS_SWITCHERS" -ge 1 ]; then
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
  echo "✓ PATCH001.07D SUCCESS"
else
  echo "========================================"
  echo "⚠ PATCH001.07D FAILED"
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
echo "      ▼"
echo "useTheme()"
echo "      │"
echo "      ▼"
echo "toggle()"
echo "      │"
echo "      ▼"
echo "ThemeService"
echo
echo "HEADER             : CANONICAL SWITCHER"
echo "STATUSBAR          : CANONICAL SWITCHER"
echo "SIDEBAR            : NOT MODIFIED"
echo "THEME PROVIDER     : NOT MODIFIED"
echo "THEME SERVICE      : NOT MODIFIED"
echo "MODULE REGISTRY    : NOT MODIFIED"
echo "NAVIGATION GRAPH   : NOT MODIFIED"
echo "ROUTER             : NOT MODIFIED"
echo
echo "Modified:"
echo "  $SWITCHER"
echo "  $TYPES"
echo "  $HEADER"
echo "  $STATUSBAR"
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
echo " PATCH001.07D SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
