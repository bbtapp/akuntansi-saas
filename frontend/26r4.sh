#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.26R4 — VISUAL CONTRACT REPAIR"
echo "========================================"

BACKUP=".patch-backups/PATCH000.26R4"

mkdir -p \
  "$BACKUP/app" \
  "$BACKUP/dashboard" \
  "$BACKUP/header" \
  "$BACKUP/workspace-switcher" \
  "$BACKUP/statusbar"

backup() {
  FILE="$1"
  DEST="$2"

  if [ -f "$FILE" ]; then
    cp "$FILE" "$DEST"
    echo "✓ backup $FILE"
  fi
}


echo
echo "[1/8] BACKUP"

backup \
  src/app/layouts/app-shell.tsx \
  "$BACKUP/app/app-shell.tsx"

backup \
  src/modules/dashboard/pages/dashboard-page.tsx \
  "$BACKUP/dashboard/dashboard-page.tsx"

backup \
  src/widgets/header/header.tsx \
  "$BACKUP/header/header.tsx"

backup \
  src/widgets/workspace-switcher/workspace-switcher.tsx \
  "$BACKUP/workspace-switcher/workspace-switcher.tsx"

backup \
  src/widgets/statusbar/StatusBarHost.tsx \
  "$BACKUP/statusbar/StatusBarHost.tsx"


echo
echo "[2/8] REPAIR APP SHELL"

python3 <<'PY'
from pathlib import Path

path = Path("src/app/layouts/app-shell.tsx")
text = path.read_text()

text = text.replace(
    'className="flex h-screen overflow-hidden bg-gradient-to-br from-slate-100 via-slate-50 to-slate-200"',
    'className="flex h-screen overflow-hidden bg-background text-foreground"'
)

text = text.replace(
    'className="mx-auto w-full max-w-[1600px] rounded-2xl border border-slate-200 bg-white p-8 shadow-sm transition-all duration-300"',
    'className="mx-auto w-full max-w-[1600px] rounded-2xl border border-border bg-card p-6 text-card-foreground shadow-sm transition-all duration-300 lg:p-8"'
)

path.write_text(text)
PY

echo "✓ AppShell migrated to semantic theme tokens"


echo
echo "[3/8] REPAIR DASHBOARD"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/modules/dashboard/pages/dashboard-page.tsx"
)

text = path.read_text()

replacements = {
    'className="rounded-xl border bg-white p-5 shadow-sm"':
        'className="rounded-xl border border-border bg-card p-5 text-card-foreground shadow-sm"',

    'className="text-sm text-gray-500"':
        'className="text-sm text-muted-foreground"',

    'className="text-gray-500"':
        'className="text-muted-foreground"',

    'className="rounded-xl border bg-white p-6 shadow-sm"':
        'className="rounded-xl border border-border bg-card p-6 text-card-foreground shadow-sm"',
}

for old, new in replacements.items():
    text = text.replace(old, new)

path.write_text(text)
PY

echo "✓ Dashboard migrated to semantic tokens"


echo
echo "[4/8] REBUILD RESPONSIVE HEADER"

cat > src/widgets/header/header.tsx <<'EOF'
import {
  Bell,
  Moon,
  Search,
  Settings,
  UserCircle2,
} from "lucide-react"

import {
  WorkspaceSwitcher,
} from "@/widgets/workspace-switcher/workspace-switcher"

import {
  Input,
} from "@/components/ui/input"

import {
  Button,
} from "@/components/ui/button"

import {
  useTheme,
} from "@/shared/theme"

export function Header() {
  const {
    mode,
    toggle,
  } = useTheme()

  return (
    <header className="sticky top-0 z-50 flex min-h-16 shrink-0 items-center gap-4 border-b border-border bg-background/95 px-4 text-foreground shadow-sm backdrop-blur-md lg:px-6">

      <div className="flex min-w-0 shrink items-center gap-3">

        <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-primary text-sm font-bold text-primary-foreground">
          E
        </div>

        <div className="hidden min-w-0 xl:block">

          <h1 className="truncate text-sm font-semibold leading-5">
            ERP Studio
          </h1>

          <p className="truncate text-xs leading-4 text-muted-foreground">
            Enterprise Platform • Workspace Ready
          </p>

        </div>

        <div className="shrink-0">
          <WorkspaceSwitcher />
        </div>

      </div>

      <div className="ml-auto flex min-w-0 items-center gap-1.5 lg:gap-2">

        <div className="relative hidden min-w-0 md:block md:w-48 lg:w-64 xl:w-80 2xl:w-[420px]">

          <Search
            className="absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground"
            size={16}
          />

          <Input
            placeholder="Search menu, customer, invoice, product..."
            className="w-full bg-background pl-9"
          />

        </div>

        <Button
          variant="ghost"
          size="icon"
          className="shrink-0"
          aria-label="Notifications"
        >
          <Bell size={18} />
        </Button>

        <Button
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

        <Button
          variant="ghost"
          size="icon"
          className="hidden shrink-0 sm:inline-flex"
          aria-label="Settings"
        >
          <Settings size={18} />
        </Button>

        <Button
          variant="outline"
          className="hidden max-w-56 shrink-0 gap-2 rounded-xl px-3 shadow-sm xl:inline-flex"
        >
          <UserCircle2
            size={18}
            className="shrink-0"
          />

          <span className="truncate">
            Administrator • Super Admin
          </span>
        </Button>

      </div>

    </header>
  )
}
EOF

echo "✓ Header rebuilt"


echo
echo "[5/8] REPAIR WORKSPACE SWITCHER"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/widgets/workspace-switcher/workspace-switcher.tsx"
)

if path.exists():
    text = path.read_text()

    text = text.replace(
        'className="text-xs text-muted-foreground"',
        'className="block text-[11px] leading-4 text-muted-foreground"'
    )

    text = text.replace(
        'className="rounded-md border bg-background px-2 py-1 text-sm font-medium"',
        'className="h-8 max-w-40 rounded-md border border-border bg-background px-2 text-sm font-medium text-foreground"'
    )

    path.write_text(text)

PY

echo "✓ WorkspaceSwitcher normalized"


echo
echo "[6/8] NORMALIZE STATUS BAR"

cat > src/widgets/statusbar/StatusBarHost.tsx <<'EOF'
import {
  useTheme,
} from "@/shared/theme"

export function StatusBarHost() {
  const {
    mode,
    toggle,
  } = useTheme()

  return (
    <footer className="flex h-9 shrink-0 items-center justify-between gap-4 border-t border-border bg-background px-4 text-xs leading-none text-foreground lg:px-6">

      <span className="truncate">
        Workspace : Default
      </span>

      <span className="hidden sm:inline">
        Ready
      </span>

      <button
        type="button"
        onClick={toggle}
        className="shrink-0 rounded px-2 py-1.5 transition-colors hover:bg-muted"
        aria-label={`Switch to ${
          mode === "light"
            ? "dark"
            : "light"
        } theme`}
      >
        {mode === "light"
          ? "Light Theme"
          : "Dark Theme"}
      </button>

      <span className="shrink-0">
        v0.1.0
      </span>

    </footer>
  )
}
EOF

echo "✓ StatusBar normalized"


echo
echo "[7/8] CONTRACT VERIFY"

echo "--- AppShell hard-coded surface ---"

grep -nE \
  'bg-white|border-slate|from-slate|via-slate|to-slate' \
  src/app/layouts/app-shell.tsx \
  || echo "✓ AppShell clean"

echo
echo "--- Dashboard hard-coded surface ---"

grep -nE \
  'bg-white|text-gray|text-slate|border-slate' \
  src/modules/dashboard/pages/dashboard-page.tsx \
  || echo "✓ Dashboard clean"

echo
echo "--- Header hard-coded surface ---"

grep -nE \
  'bg-white|text-gray|text-slate|border-slate|bg-slate' \
  src/widgets/header/header.tsx \
  || echo "✓ Header clean"

echo
echo "--- Semantic tokens ---"

grep -nE \
  'bg-background|text-foreground|bg-card|text-card-foreground|text-muted-foreground|border-border' \
  src/app/layouts/app-shell.tsx \
  src/modules/dashboard/pages/dashboard-page.tsx \
  src/widgets/header/header.tsx \
  src/widgets/statusbar/StatusBarHost.tsx \
  || true


echo
echo "[8/8] TYPESCRIPT + BUILD GATE"

npx tsc -b --pretty false 2>&1 \
  | tee /tmp/patch00026r4-tsc.log || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    /tmp/patch00026r4-tsc.log || true
)

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then

  npm run build \
    >/tmp/patch00026r4-build.log 2>&1

  BUILD_EXIT=$?

fi

echo
echo "========================================"
echo " PATCH000.26R4 RESULT"
echo "========================================"

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ BUILD FAILED"
  echo
  tail -80 /tmp/patch00026r4-build.log \
    2>/dev/null || true
fi

echo
echo "SOURCE MODIFIED : YES"
echo "PLATFORM MODIFIED : NO"

if [ "$TSC_ERRORS" -eq 0 ] && \
   [ "$BUILD_EXIT" -eq 0 ]; then

  echo
  echo "✓ PATCH000.26R4 SUCCESS"
  echo "VISUAL CONTRACT : REPAIRED"

else

  echo
  echo "⚠ PATCH000.26R4 requires analysis."
  echo "Do not continue to Platform."

fi

echo "========================================"
echo " PATCH000.26R4 SELESAI"
echo "========================================"
