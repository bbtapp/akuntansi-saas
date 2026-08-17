#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.48R — ERASABLE SYNTAX REPAIR"
echo "========================================"

FILE="src/shared/workspace/services/WorkspaceService.ts"
BACKUP=".patch-backups/PATCH000.48R"
OUT="/tmp/patch00048r"

rm -rf "$OUT"
mkdir -p "$OUT" "$BACKUP"


echo
echo "[1/7] BASELINE + BACKUP"

cp "$FILE" \
  "$BACKUP/WorkspaceService.ts"

echo "✓ WorkspaceService backed up"

echo
echo "--- current constructor ---"

grep -n -A8 -B3 \
  'constructor' "$FILE" || true


echo
echo "[2/7] REPAIR CONSTRUCTOR"

python3 - <<'PY'
from pathlib import Path

path = Path(
    "src/shared/workspace/services/WorkspaceService.ts"
)

text = path.read_text()

old = '''  constructor(
    private readonly registry:
      WorkspaceRegistry,
  ) {}'''

new = '''  private readonly registry:
    WorkspaceRegistry

  constructor(
    registry: WorkspaceRegistry,
  ) {
    this.registry = registry
  }'''

if old not in text:
    raise SystemExit(
        "ERROR: expected constructor block not found"
    )

path.write_text(
    text.replace(old, new, 1)
)

print("✓ constructor parameter property removed")
PY


echo
echo "[3/7] SOURCE VERIFY"

cat "$FILE"

PARAMETER_PROPERTY_HITS=$(
  grep -c -E \
    'constructor[[:space:]]*\([^)]*(private|public|protected|readonly)' \
    "$FILE" \
    2>/dev/null || true
)

echo
echo "Parameter property hits : $PARAMETER_PROPERTY_HITS"


echo
echo "[4/7] TYPESCRIPT GATE"

npx tsc -b --pretty false \
  > "$OUT/tsc.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc.log" || true
)

echo "TypeScript errors : $TSC_ERRORS"

if [ "$TSC_ERRORS" -ne 0 ]; then
  echo
  cat "$OUT/tsc.log"
fi


echo
echo "[5/7] SERVICE BEHAVIOR PROBE"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-service-repair.test.ts"

mkdir -p "$TEST_DIR"

cat > "$TEST_FILE" <<'EOF'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceService,
} from "../services"

function createService() {
  const registry =
    new WorkspaceRegistry()

  const workspaces:
    Workspace[] = [
      {
        id: "main",
        name: "Main Workspace",
        enabled: true,
      },
      {
        id: "disabled",
        name: "Disabled Workspace",
        enabled: false,
      },
    ]

  for (const workspace of workspaces) {
    registry.register(workspace)
  }

  return new WorkspaceService(
    registry,
  )
}

describe(
  "WorkspaceService repair verification",
  () => {
    it(
      "lists registered workspaces",
      () => {
        const service =
          createService()

        expect(
          service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "gets workspace by id",
      () => {
        const service =
          createService()

        expect(
          service.get("main")?.id,
        ).toBe("main")
      },
    )

    it(
      "starts without selection",
      () => {
        const service =
          createService()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "selects enabled workspace",
      () => {
        const service =
          createService()

        service.select("main")

        expect(
          service.getActive()?.id,
        ).toBe("main")
      },
    )

    it(
      "rejects unknown workspace",
      () => {
        const service =
          createService()

        expect(
          () => service.select("unknown"),
        ).toThrow(
          "Workspace not found: unknown",
        )
      },
    )

    it(
      "rejects disabled workspace",
      () => {
        const service =
          createService()

        expect(
          () => service.select("disabled"),
        ).toThrow(
          "Workspace disabled: disabled",
        )
      },
    )

    it(
      "clears selection",
      () => {
        const service =
          createService()

        service.select("main")
        service.clearSelection()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )
  },
)
EOF

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

rm -f "$TEST_FILE"

rmdir "$TEST_DIR" \
  2>/dev/null || true

echo
echo "Vitest exit : $TEST_EXIT"


echo
echo "[6/7] BUILD + RUNTIME GATE"

BUILD_EXIT=0

npm run build \
  > "$OUT/build.log" 2>&1 ||
  BUILD_EXIT=$?

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "Build exit      : $BUILD_EXIT"
echo "Dev HTTP status : $HTTP_STATUS"

if [ "$BUILD_EXIT" -ne 0 ]; then
  echo
  echo "===== BUILD FAILURE ====="
  tail -n 100 "$OUT/build.log"
fi


echo
echo "[7/7] FINAL RESULT"

ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"

ENGINE_DOMAIN_IMPORTS=0

if [ -f "$ENGINE_FILE" ]; then
  ENGINE_DOMAIN_IMPORTS=$(
    grep -c -E \
      'shared/workspace|shared/workspaces|@/workspaces' \
      "$ENGINE_FILE" \
      2>/dev/null || true
  )
fi

[ -n "$ENGINE_DOMAIN_IMPORTS" ] ||
  ENGINE_DOMAIN_IMPORTS=0


echo
echo "========================================"
echo " PATCH000.48R RESULT"
echo "========================================"

echo "Parameter property hits : $PARAMETER_PROPERTY_HITS"
echo "Test exit               : $TEST_EXIT"
echo "TypeScript errors       : $TSC_ERRORS"
echo "Build exit              : $BUILD_EXIT"
echo "Dev HTTP status         : $HTTP_STATUS"
echo "Engine domain imports   : $ENGINE_DOMAIN_IMPORTS"

echo
echo "----------------------------------------"

[ "$PARAMETER_PROPERTY_HITS" -eq 0 ] &&
  echo "✓ ERASABLE SYNTAX CLEAN" ||
  echo "⚠ PARAMETER PROPERTY REMAINS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ SERVICE TESTS PASS" ||
  echo "⚠ SERVICE TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"


if \
  [ "$PARAMETER_PROPERTY_HITS" -eq 0 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.48R SUCCESS"
  echo
  echo "WORKSPACE CONTRACTS : READY"
  echo "WORKSPACE REGISTRY  : READY"
  echo "WORKSPACE SERVICE   : READY"
  echo "ERASABLE SYNTAX     : CLEAN"
  echo "ENGINE INTEGRATION  : NOT STARTED"
  echo "========================================"

  echo
  echo "NEXT:"
  echo "PATCH000.49 — WORKSPACE CONFIG FOUNDATION"
fi

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.48R SELESAI"
echo "========================================"
