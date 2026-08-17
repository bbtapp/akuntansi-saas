#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.30 — PLATFORM LIFECYCLE FOUNDATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.30"
OUT="/tmp/patch00030"

rm -rf "$OUT"
mkdir -p "$BACKUP" "$OUT"

backup() {
  FILE="$1"

  if [ -f "$FILE" ]; then
    DEST="$BACKUP/$FILE"
    mkdir -p "$(dirname "$DEST")"
    cp "$FILE" "$DEST"
    echo "✓ backup $FILE"
  fi
}

echo
echo "[1/8] BACKUP"

for FILE in \
  src/shared/platform/context/PlatformContext.tsx \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
  src/shared/platform/runtime/PlatformRuntime.ts \
  src/shared/platform/index.ts
do
  backup "$FILE"
done


echo
echo "[2/8] CANONICALIZE PLATFORM CONTEXT"

cat > src/shared/platform/context/PlatformContext.tsx <<'EOF'
import {
  createContext,
} from "react"

import type {
  PlatformContextValue,
} from "../contracts"

export const PlatformContext =
  createContext<PlatformContextValue | null>(
    null,
  )
EOF

echo "✓ PlatformContext uses PlatformContextValue"


echo
echo "[3/8] CANONICALIZE PLATFORM RUNTIME"

cat > src/shared/platform/runtime/PlatformRuntime.ts <<'EOF'
import {
  PlatformBootstrap,
} from "../bootstrap"

export class PlatformRuntime {
  readonly bootstrap: PlatformBootstrap

  private started = false

  constructor(
    bootstrap: PlatformBootstrap =
      new PlatformBootstrap(),
  ) {
    this.bootstrap = bootstrap
  }

  get isStarted(): boolean {
    return this.started
  }

  async start(): Promise<void> {
    if (this.started) {
      return
    }

    await this.bootstrap.initialize()

    this.started = true
  }

  async stop(): Promise<void> {
    if (!this.started) {
      return
    }

    await this.bootstrap.dispose()

    this.started = false
  }
}
EOF

echo "✓ PlatformRuntime lifecycle guarded"


echo
echo "[4/8] REBUILD PLATFORM PROVIDER"

cat > src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx <<'EOF'
import {
  useEffect,
  useMemo,
  useState,
} from "react"

import type {
  PropsWithChildren,
} from "react"

import {
  PlatformBootstrap,
} from "../../bootstrap"

import {
  PlatformContext,
} from "../../context"

import type {
  PlatformContextValue,
  PlatformState,
} from "../../contracts"

import {
  PlatformRuntime,
} from "../../runtime"

const initialState: PlatformState = {
  status: "idle",
  error: null,
}

export function PlatformProvider({
  children,
}: PropsWithChildren) {
  const bootstrap = useMemo(
    () => new PlatformBootstrap(),
    [],
  )

  const runtime = useMemo(
    () => new PlatformRuntime(bootstrap),
    [bootstrap],
  )

  const [state, setState] =
    useState<PlatformState>(
      initialState,
    )

  useEffect(() => {
    let active = true

    const start = async () => {
      if (active) {
        setState({
          status: "initializing",
          error: null,
        })
      }

      try {
        await runtime.start()

        if (active) {
          setState({
            status: "ready",
            error: null,
          })
        }
      } catch (error) {
        if (active) {
          setState({
            status: "error",
            error:
              error instanceof Error
                ? error
                : new Error(
                    "Platform initialization failed",
                  ),
          })
        }
      }
    }

    void start()

    return () => {
      active = false

      void runtime.stop()
    }
  }, [runtime])

  const value =
    useMemo<PlatformContextValue>(
      () => ({
        services: {
          registry: bootstrap.registry,
          manager: bootstrap.manager,
        },
        state,
      }),
      [
        bootstrap,
        state,
      ],
    )

  return (
    <PlatformContext.Provider
      value={value}
    >
      {children}
    </PlatformContext.Provider>
  )
}
EOF

echo "✓ PlatformProvider lifecycle foundation created"


echo
echo "[5/8] EXPORT RUNTIME"

if ! grep -q \
  'export \* from "./runtime"' \
  src/shared/platform/index.ts
then
  printf '\nexport * from "./runtime"\n' \
    >> src/shared/platform/index.ts
fi

echo "✓ runtime exported"


echo
echo "[6/8] CONTRACT VERIFY"

echo
echo "--- context ---"

grep -nE \
  'PlatformContextValue|createContext' \
  src/shared/platform/context/PlatformContext.tsx \
  || true

echo
echo "--- provider lifecycle ---"

grep -nE \
  'PlatformRuntime|initializing|ready|error|runtime.start|runtime.stop|services' \
  src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx \
  || true

echo
echo "--- runtime guard ---"

grep -nE \
  'started|isStarted|start|stop' \
  src/shared/platform/runtime/PlatformRuntime.ts \
  || true

echo
echo "--- main.tsx Platform references ---"

MAIN_REFS=$(
  grep -cE \
    'PlatformProvider|usePlatform|PlatformRuntime|PlatformBootstrap' \
    src/main.tsx || true
)

echo "main.tsx Platform refs : $MAIN_REFS"


echo
echo "[7/8] TYPESCRIPT + BUILD GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
  "$OUT/tsc.log" || true
)

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?
fi

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"


echo
echo "[8/8] RUNTIME BASELINE"

HTTP_STATUS=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

DEFAULT_MANIFESTS=$(
  grep -c \
    'defaultManifests.*=.*\[\]' \
    src/shared/platform/bootstrap/defaultManifests.ts \
    || true
)

echo
echo "========================================"
echo " PATCH000.30 RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Empty Platform files   : $EMPTY"
echo "main.tsx Platform refs : $MAIN_REFS"

echo
echo "----------------------------------------"

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED/SKIPPED"
fi

if [ "$HTTP_STATUS" = "200" ]; then
  echo "✓ DEV RUNTIME PRESERVED"
else
  echo "⚠ DEV SERVER HTTP $HTTP_STATUS"
fi

if [ "$EMPTY" -eq 0 ]; then
  echo "✓ NO EMPTY PLATFORM FILES"
else
  echo "⚠ EMPTY PLATFORM FILES"
fi

if [ "$MAIN_REFS" -eq 0 ]; then
  echo "✓ PLATFORM NOT ROOT-WIRED"
else
  echo "⚠ PLATFORM ALREADY REFERENCED BY main.tsx"
fi

if [ "$DEFAULT_MANIFESTS" -gt 0 ]; then
  echo "✓ DEFAULT MANIFESTS REMAIN EMPTY"
else
  echo "○ inspect defaultManifests manually"
fi

echo
echo "SOURCE MODIFIED   : YES"
echo "PLATFORM MODIFIED : YES"
echo
echo "NOT MODIFIED:"
echo "  main.tsx"
echo "  defaultManifests.ts"
echo "  Theme Engine"
echo "  Visual Contract"
echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.31 — PLATFORM LIFECYCLE HARDENING"

echo "========================================"
echo " PATCH000.30 SELESAI"
echo "========================================"
