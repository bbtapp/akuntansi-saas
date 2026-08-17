#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.37 — FIRST ENGINE ACTIVATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.37"
OUT="/tmp/patch00037"

ENGINE_DIR="src/shared/platform/engines/core"
ENGINE_FILE="$ENGINE_DIR/CoreEngine.ts"
ENGINE_INDEX="$ENGINE_DIR/index.ts"
ENGINES_INDEX="src/shared/platform/engines/index.ts"

MANIFESTS="src/shared/platform/bootstrap/defaultManifests.ts"
PROVIDER="src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx"

rm -rf "$OUT"
mkdir -p \
  "$OUT" \
  "$BACKUP" \
  "$ENGINE_DIR"

echo
echo "[1/9] PRE-FLIGHT"

npx tsc -b --pretty false \
  > "$OUT/pre-tsc.log" 2>&1 || true

PRE_TSC=$(
  grep -c 'error TS' \
  "$OUT/pre-tsc.log" || true
)

HTTP_PRE=$(
  curl -s -o /dev/null -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_PRE" ] || HTTP_PRE="000"

echo "TypeScript errors : $PRE_TSC"
echo "Dev HTTP status   : $HTTP_PRE"

if [ "$PRE_TSC" -ne 0 ]; then
  echo "✗ baseline compiler not clean"
  exit 1
fi


echo
echo "[2/9] BACKUP"

mkdir -p \
  "$BACKUP/bootstrap" \
  "$BACKUP/provider"

cp "$MANIFESTS" \
  "$BACKUP/bootstrap/defaultManifests.ts"

cp "$PROVIDER" \
  "$BACKUP/provider/PlatformProvider.tsx"

echo "✓ production files backed up"


echo
echo "[3/9] CREATE CORE ENGINE"

cat > "$ENGINE_FILE" <<'EOF'
import type {
  Engine,
} from "../../contracts"

export class CoreEngine
  implements Engine {

  readonly id = "core"

  readonly name = "Core Engine"

  private initialized = false

  get isInitialized(): boolean {
    return this.initialized
  }

  initialize(): void {
    if (this.initialized) {
      return
    }

    this.initialized = true
  }

  dispose(): void {
    if (!this.initialized) {
      return
    }

    this.initialized = false
  }
}
EOF

cat > "$ENGINE_INDEX" <<'EOF'
export * from "./CoreEngine"
EOF

cat > "$ENGINES_INDEX" <<'EOF'
export * from "./core"
EOF

echo "✓ CoreEngine created"


echo
echo "[4/9] ACTIVATE DEFAULT MANIFEST"

cat > "$MANIFESTS" <<'EOF'
import {
  CoreEngine,
} from "../engines"

import type {
  EngineManifest,
} from "../manifests"

export const defaultManifests:
  EngineManifest[] = [
    {
      id: "core",
      name: "Core Engine",
      version: "1.0.0",
      description:
        "Platform core lifecycle engine",
      enabled: true,
      dependsOn: [],
      engine: new CoreEngine(),
    },
  ]
EOF

echo "✓ CoreEngine manifest activated"


echo
echo "[5/9] CONNECT MANIFESTS TO PROVIDER"

python3 - <<'PY'
from pathlib import Path

path = Path(
    "src/shared/platform/providers/"
    "PlatformProvider/PlatformProvider.tsx"
)

text = path.read_text()

old = '''import {
  PlatformBootstrap,
} from "../../bootstrap"
'''

new = '''import {
  defaultManifests,
  PlatformBootstrap,
} from "../../bootstrap"
'''

if old not in text:
    raise SystemExit(
        "PlatformBootstrap import anchor not found"
    )

text = text.replace(
    old,
    new,
    1,
)

old = '''  const bootstrap = useMemo(
    () => new PlatformBootstrap(),
    [],
  )
'''

new = '''  const bootstrap = useMemo(
    () => {
      const instance =
        new PlatformBootstrap()

      instance.registerMany(
        defaultManifests,
      )

      return instance
    },
    [],
  )
'''

if old not in text:
    raise SystemExit(
        "bootstrap construction anchor not found"
    )

text = text.replace(
    old,
    new,
    1,
)

path.write_text(text)
PY

echo "✓ default manifests connected"


echo
echo "[6/9] CONTRACT VERIFY"

echo
echo "--- CoreEngine ---"
cat "$ENGINE_FILE"

echo
echo "--- default manifests ---"
cat "$MANIFESTS"

echo
echo "--- provider registration ---"

grep -nE \
  'defaultManifests|registerMany|PlatformBootstrap' \
  "$PROVIDER" || true

CORE_MANIFEST=$(
  grep -c \
    'id: "core"' \
    "$MANIFESTS" || true
)

REGISTER_REFS=$(
  grep -c \
    'registerMany' \
    "$PROVIDER" || true
)

echo
echo "Core manifest refs      : $CORE_MANIFEST"
echo "Provider register refs  : $REGISTER_REFS"


echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  set +e

  npm run build \
    > "$OUT/build.log" 2>&1

  BUILD_EXIT=$?

  set -e
fi

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"


echo
echo "[8/9] DEV RUNTIME"

HTTP_STATUS="000"

for ATTEMPT in 1 2 3 4 5
do
  HTTP_STATUS=$(
    curl -s -o /dev/null -w '%{http_code}' \
      http://127.0.0.1:5173/dashboard \
      2>/dev/null || true
  )

  [ -n "$HTTP_STATUS" ] ||
    HTTP_STATUS="000"

  [ "$HTTP_STATUS" = "200" ] &&
    break

  sleep 1
done

EMPTY=$(
  find src/shared/platform \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo "Dev HTTP status      : $HTTP_STATUS"
echo "Empty Platform files : $EMPTY"


echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.37 RESULT"
echo "========================================"

echo "TypeScript errors      : $TSC_ERRORS"
echo "Build exit             : $BUILD_EXIT"
echo "Dev HTTP status        : $HTTP_STATUS"
echo "Empty Platform files   : $EMPTY"
echo "Core manifest refs     : $CORE_MANIFEST"
echo "Provider register refs : $REGISTER_REFS"

echo
echo "----------------------------------------"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] \
  && echo "✓ DEV RUNTIME HEALTHY" \
  || echo "⚠ DEV SERVER HTTP $HTTP_STATUS"

[ "$EMPTY" -eq 0 ] \
  && echo "✓ NO EMPTY PLATFORM FILES" \
  || echo "⚠ EMPTY PLATFORM FILES"

[ "$CORE_MANIFEST" -eq 1 ] \
  && echo "✓ CORE MANIFEST ACTIVE" \
  || echo "⚠ CORE MANIFEST CONTRACT FAILED"

[ "$REGISTER_REFS" -eq 1 ] \
  && echo "✓ DEFAULT MANIFEST ACTIVATION WIRED" \
  || echo "⚠ MANIFEST ACTIVATION CONTRACT FAILED"

echo
echo "ACTIVATION PATH:"
echo "defaultManifests"
echo "      ↓"
echo "PlatformProvider"
echo "      ↓"
echo "PlatformBootstrap"
echo "      ↓"
echo "EngineLoader"
echo "      ↓"
echo "DefaultEngineRegistry"
echo "      ↓"
echo "DefaultEngineManager"
echo "      ↓"
echo "CoreEngine"

echo
echo "MODIFIED:"
echo "  PlatformProvider"
echo "  defaultManifests.ts"
echo "  engines/core/CoreEngine.ts"
echo "  engines/core/index.ts"
echo "  engines/index.ts"

echo
echo "NOT MODIFIED:"
echo "  main.tsx"
echo "  EngineLoader"
echo "  EngineManager"
echo "  EngineRegistry"
echo "  lifecycle contracts"
echo "  Theme Engine"
echo "  Workspace Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.38 — CORE ENGINE RUNTIME PROBE"

echo "========================================"
echo " PATCH000.37 SELESAI"
echo "========================================"
