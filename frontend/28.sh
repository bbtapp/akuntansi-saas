#!/usr/bin/env bash

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.28 — PLATFORM CONTRACT CANONICALIZATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.28"
OUT="/tmp/patch00028"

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
  src/shared/platform/index.ts \
  src/shared/platform/contracts/index.ts \
  src/shared/platform/contracts/PlatformContext.ts \
  src/shared/platform/contracts/PlatformProvider.ts \
  src/shared/platform/contracts/PlatformServices.ts \
  src/shared/platform/contracts/PlatformState.ts \
  src/shared/platform/registry/EngineCollection.ts \
  src/shared/platform/registry/EngineManager.ts \
  src/shared/platform/registry/EngineRegistry.ts
do
  backup "$FILE"
done


echo
echo "[2/8] CANONICAL PLATFORM CONTRACTS"

cat > src/shared/platform/contracts/PlatformServices.ts <<'EOF'
import type { EngineManager } from "./EngineManager"
import type { EngineRegistry } from "./EngineRegistry"

export interface PlatformServices {
  registry: EngineRegistry
  manager: EngineManager
}
EOF

cat > src/shared/platform/contracts/PlatformState.ts <<'EOF'
export type PlatformStatus =
  | "idle"
  | "initializing"
  | "ready"
  | "disposing"
  | "disposed"
  | "error"

export interface PlatformState {
  status: PlatformStatus
  error: Error | null
}
EOF

cat > src/shared/platform/contracts/PlatformContext.ts <<'EOF'
import type { PlatformServices } from "./PlatformServices"
import type { PlatformState } from "./PlatformState"

export interface PlatformContextValue {
  services: PlatformServices
  state: PlatformState
}
EOF

cat > src/shared/platform/contracts/PlatformProvider.ts <<'EOF'
import type { PropsWithChildren } from "react"

export type PlatformProviderProps =
  PropsWithChildren
EOF

echo "✓ Platform contracts created"


echo
echo "[3/8] REPAIR CONTRACT BARREL"

cat > src/shared/platform/contracts/index.ts <<'EOF'
export * from "./Engine"
export * from "./EngineDescriptor"
export * from "./EngineManager"
export * from "./EngineRegistry"
export * from "./PlatformContext"
export * from "./PlatformProvider"
export * from "./PlatformServices"
export * from "./PlatformState"
EOF

echo "✓ contract barrel canonicalized"


echo
echo "[4/8] REMOVE EMPTY REGISTRY SHADOW FILES"

for FILE in \
  src/shared/platform/registry/EngineCollection.ts \
  src/shared/platform/registry/EngineManager.ts \
  src/shared/platform/registry/EngineRegistry.ts
do
  if [ -f "$FILE" ] && [ ! -s "$FILE" ]; then
    rm "$FILE"
    echo "✓ removed empty shadow $FILE"
  else
    echo "○ preserved $FILE"
  fi
done

cat > src/shared/platform/registry/index.ts <<'EOF'
export * from "./DefaultEngineManager"
export * from "./DefaultEngineRegistry"
EOF

echo "✓ registry barrel canonicalized"


echo
echo "[5/8] QUARANTINE LEGACY COMPOSITION PROVIDER"

LEGACY="src/shared/platform/PlatformProvider"
QUARANTINE="src/shared/platform/legacy"

if [ -d "$LEGACY" ]; then

  mkdir -p "$QUARANTINE"

  if [ -f "$LEGACY/PlatformProvider.tsx" ]; then
    mv \
      "$LEGACY/PlatformProvider.tsx" \
      "$QUARANTINE/LegacyPlatformComposition.tsx"

    python3 <<'PY'
from pathlib import Path

p = Path(
    "src/shared/platform/legacy/"
    "LegacyPlatformComposition.tsx"
)

text = p.read_text()

text = text.replace(
    "interface PlatformProviderProps",
    "interface LegacyPlatformCompositionProps",
)

text = text.replace(
    "export function PlatformProvider(",
    "export function LegacyPlatformComposition(",
)

text = text.replace(
    "}: PlatformProviderProps)",
    "}: LegacyPlatformCompositionProps)",
)

p.write_text(text)
PY

    echo "✓ legacy composition quarantined"
  fi

  rm -f "$LEGACY/index.ts"

  rmdir "$LEGACY" 2>/dev/null || true

else
  echo "○ legacy provider directory already absent"
fi


echo
echo "[6/8] VERIFY CANONICAL PROVIDER"

CANONICAL_PROVIDER="src/shared/platform/providers/PlatformProvider/PlatformProvider.tsx"

if [ -f "$CANONICAL_PROVIDER" ]; then
  echo "✓ canonical provider exists"
else
  echo "✗ canonical provider missing"
fi

echo
echo "--- provider declarations ---"

grep -RniE \
  'export function PlatformProvider|export type PlatformProviderProps|export interface PlatformProviderProps' \
  src/shared/platform \
  --include='*.ts' \
  --include='*.tsx' \
  2>/dev/null || true

echo
echo "--- empty platform files after repair ---"

find src/shared/platform \
  -type f \
  \( -name '*.ts' -o -name '*.tsx' \) \
  -size 0 \
  -print \
  | sort \
  | tee "$OUT/empty.txt"

EMPTY=$(
  grep -c . "$OUT/empty.txt" || true
)

echo "Empty Platform files : $EMPTY"


echo
echo "[7/8] TYPESCRIPT GATE"

npx tsc -b --pretty false 2>&1 \
  | tee "$OUT/tsc.log" || true

TSC_ERRORS=$(
  grep -c 'error TS' "$OUT/tsc.log" || true
)

echo "TypeScript errors : $TSC_ERRORS"


echo
echo "[8/8] PRODUCTION + RUNTIME GATE"

BUILD_EXIT=99

if [ "$TSC_ERRORS" -eq 0 ]; then
  npm run build >"$OUT/build.log" 2>&1
  BUILD_EXIT=$?
fi

HTTP_STATUS=$(
  curl \
    -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] || HTTP_STATUS="000"

PROVIDER_IMPLS=$(
  grep -RIl \
    'export function PlatformProvider' \
    src/shared/platform \
    --include='*.tsx' \
    2>/dev/null \
    | wc -l
)

echo
echo "========================================"
echo " PATCH000.28 RESULT"
echo "========================================"

echo "TypeScript errors          : $TSC_ERRORS"
echo "Build exit                 : $BUILD_EXIT"
echo "Dev HTTP status            : $HTTP_STATUS"
echo "PlatformProvider TSX impls : $PROVIDER_IMPLS"
echo "Empty Platform files       : $EMPTY"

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
  echo "⚠ DEV SERVER NOT REACHABLE"
fi

if [ "$PROVIDER_IMPLS" -eq 1 ]; then
  echo "✓ SINGLE CANONICAL PLATFORM PROVIDER"
else
  echo "⚠ PLATFORM PROVIDER AMBIGUITY REMAINS"
fi

if [ "$EMPTY" -eq 0 ]; then
  echo "✓ NO EMPTY PLATFORM SKELETONS"
else
  echo "⚠ EMPTY PLATFORM FILES REMAIN"
fi

echo
echo "SOURCE MODIFIED   : YES"
echo "PLATFORM MODIFIED : YES"
echo
echo "IMPORTANT:"
echo "Platform runtime is NOT integrated into main.tsx."
echo "defaultManifests is NOT modified."
echo "Theme/Visual contracts are NOT modified."

echo "========================================"
echo " PATCH000.28 SELESAI"
echo "========================================"
