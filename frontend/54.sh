#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.54 — WORKSPACE RUNTIME OWNERSHIP CONTRACT"
echo "========================================"

OUT="/tmp/patch00054"
BACKUP=".patch-backups/PATCH000.54"

RUNTIME_DIR="src/shared/workspace/runtime"
RUNTIME_FILE="$RUNTIME_DIR/WorkspaceRuntime.ts"
RUNTIME_INDEX="$RUNTIME_DIR/index.ts"
ROOT_INDEX="src/shared/workspace/index.ts"

ENGINE_FILE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
PROVIDER_FILE="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-runtime.test.ts"

rm -rf "$OUT"
mkdir -p "$OUT" "$BACKUP"

echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_BEFORE=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_BEFORE" ] ||
  HTTP_BEFORE="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_BEFORE"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "ERROR: dirty TypeScript baseline"
  cat "$OUT/tsc-before.log"
  exit 1
fi


echo
echo "[2/8] BACKUP"

for file in \
  "$RUNTIME_FILE" \
  "$RUNTIME_INDEX" \
  "$ROOT_INDEX"
do
  if [ -f "$file" ]; then
    mkdir -p "$BACKUP/$(dirname "$file")"
    cp "$file" "$BACKUP/$file"
    echo "✓ backup $file"
  fi
done


echo
echo "[3/8] CREATE WORKSPACE RUNTIME"

mkdir -p "$RUNTIME_DIR"

cat > "$RUNTIME_FILE" <<'EOF'
import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceService,
} from "../services"

export class WorkspaceRuntime {
  readonly registry:
    WorkspaceRegistry

  readonly service:
    WorkspaceService

  constructor(
    workspaces: readonly Workspace[],
  ) {
    const registry =
      new WorkspaceRegistry()

    for (const workspace of workspaces) {
      registry.register(workspace)
    }

    this.registry = registry
    this.service =
      new WorkspaceService(registry)
  }
}
EOF

cat > "$RUNTIME_INDEX" <<'EOF'
export * from "./WorkspaceRuntime"
EOF

echo "✓ WorkspaceRuntime created"


echo
echo "[4/8] EXPORT RUNTIME"

if ! grep -q \
  'export \* from "./runtime"' \
  "$ROOT_INDEX"
then
  printf '\nexport * from "./runtime"\n' \
    >> "$ROOT_INDEX"
fi

echo "✓ runtime exported"

echo
echo "===== WorkspaceRuntime ====="
cat "$RUNTIME_FILE"

echo
echo "===== runtime barrel ====="
cat "$RUNTIME_INDEX"

echo
echo "===== workspace root barrel ====="
cat "$ROOT_INDEX"


echo
echo "[5/8] CREATE OWNERSHIP TEST"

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
  WorkspaceRuntime,
} from "../runtime"

describe(
  "WorkspaceRuntime ownership",
  () => {
    const workspaces:
      readonly Workspace[] = [
        {
          id: "alpha",
          name: "Alpha",
          enabled: true,
        },
        {
          id: "beta",
          name: "Beta",
          enabled: true,
        },
      ]

    it(
      "owns registry",
      () => {
        const runtime =
          new WorkspaceRuntime(workspaces)

        expect(
          runtime.registry.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "owns service",
      () => {
        const runtime =
          new WorkspaceRuntime(workspaces)

        expect(
          runtime.service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "shares one registry with service",
      () => {
        const runtime =
          new WorkspaceRuntime(workspaces)

        runtime.registry.register({
          id: "gamma",
          name: "Gamma",
          enabled: true,
        })

        expect(
          runtime.service.get("gamma")?.id,
        ).toBe("gamma")
      },
    )

    it(
      "supports workspace selection",
      () => {
        const runtime =
          new WorkspaceRuntime(workspaces)

        runtime.service.select("beta")

        expect(
          runtime.service
            .getActive()?.id,
        ).toBe("beta")
      },
    )

    it(
      "rejects duplicate workspace ids",
      () => {
        const duplicates:
          readonly Workspace[] = [
            {
              id: "same",
              name: "First",
              enabled: true,
            },
            {
              id: "same",
              name: "Second",
              enabled: true,
            },
          ]

        expect(
          () =>
            new WorkspaceRuntime(
              duplicates,
            ),
        ).toThrow(
          "Workspace already registered: same",
        )
      },
    )
  },
)
EOF

echo "✓ temporary runtime tests created"


echo
echo "[6/8] EXECUTE RUNTIME TESTS"

LIST_EXIT=0

npx vitest list "$TEST_FILE" \
  > "$OUT/list.log" 2>&1 ||
  LIST_EXIT=$?

cat "$OUT/list.log"

DISCOVERED=$(
  grep -c \
    'workspace-runtime.test.ts >' \
    "$OUT/list.log" || true
)

TEST_EXIT=0

npx vitest run "$TEST_FILE" \
  > "$OUT/vitest.log" 2>&1 ||
  TEST_EXIT=$?

cat "$OUT/vitest.log"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $DISCOVERED"
echo "Vitest exit      : $TEST_EXIT"

rm -f "$TEST_FILE"
rmdir "$TEST_DIR" \
  2>/dev/null || true

echo "✓ temporary runtime tests removed"


echo
echo "[7/8] ENGINEERING + ISOLATION GATES"

npx tsc -b --pretty false \
  > "$OUT/tsc-after.log" 2>&1 || true

TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-after.log" || true
)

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

ENGINE_DOMAIN_IMPORTS=$(
  grep -c -E \
    'shared/workspace|shared/workspaces|@/workspaces' \
    "$ENGINE_FILE" \
    2>/dev/null || true
)

PROVIDER_RUNTIME_IMPORTS=$(
  grep -c \
    'WorkspaceRuntime' \
    "$PROVIDER_FILE" \
    2>/dev/null || true
)

MAIN_WORKSPACE_REFS=$(
  grep -c -E \
    'WorkspaceProvider|shared/workspace' \
    src/main.tsx \
    2>/dev/null || true
)

RUNTIME_REGISTRY_CREATION=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$RUNTIME_FILE" || true
)

RUNTIME_SERVICE_CREATION=$(
  grep -c \
    'new WorkspaceService' \
    "$RUNTIME_FILE" || true
)

PROVIDER_REGISTRY_CREATION=$(
  grep -c \
    'new WorkspaceRegistry' \
    "$PROVIDER_FILE" || true
)

PROVIDER_SERVICE_CREATION=$(
  grep -c \
    'new WorkspaceService' \
    "$PROVIDER_FILE" || true
)

echo "TypeScript errors          : $TSC_ERRORS"
echo "Build exit                 : $BUILD_EXIT"
echo "Dev HTTP status            : $HTTP_STATUS"
echo "Runtime registry creation  : $RUNTIME_REGISTRY_CREATION"
echo "Runtime service creation   : $RUNTIME_SERVICE_CREATION"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo "Provider runtime imports   : $PROVIDER_RUNTIME_IMPORTS"
echo "Engine domain imports      : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"


echo
echo "[8/8] RESULT"
echo
echo "========================================"
echo " PATCH000.54 RESULT"
echo "========================================"

echo "Test discovery exit        : $LIST_EXIT"
echo "Tests discovered           : $DISCOVERED"
echo "Test execution exit        : $TEST_EXIT"
echo "TypeScript errors          : $TSC_ERRORS"
echo "Build exit                 : $BUILD_EXIT"
echo "Dev HTTP status            : $HTTP_STATUS"
echo
echo "Runtime registry creation  : $RUNTIME_REGISTRY_CREATION"
echo "Runtime service creation   : $RUNTIME_SERVICE_CREATION"
echo "Provider registry creation : $PROVIDER_REGISTRY_CREATION"
echo "Provider service creation  : $PROVIDER_SERVICE_CREATION"
echo "Provider runtime imports   : $PROVIDER_RUNTIME_IMPORTS"
echo "Engine domain imports      : $ENGINE_DOMAIN_IMPORTS"
echo "main.tsx workspace refs    : $MAIN_WORKSPACE_REFS"

echo
echo "----------------------------------------"

[ "$DISCOVERED" -eq 5 ] &&
  echo "✓ 5 RUNTIME TESTS DISCOVERED" ||
  echo "⚠ EXPECTED 5 TESTS"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ WORKSPACE RUNTIME TESTS PASS" ||
  echo "⚠ WORKSPACE RUNTIME TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $HTTP_STATUS"

[ "$RUNTIME_REGISTRY_CREATION" -eq 1 ] &&
  [ "$RUNTIME_SERVICE_CREATION" -eq 1 ] &&
  echo "✓ WORKSPACE RUNTIME OWNS DOMAIN SERVICES" ||
  echo "⚠ RUNTIME OWNERSHIP INVALID"

[ "$PROVIDER_RUNTIME_IMPORTS" -eq 0 ] &&
  echo "✓ PROVIDER MIGRATION NOT STARTED" ||
  echo "⚠ PROVIDER ALREADY CONSUMES RUNTIME"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ ENGINE INTEGRATION NOT STARTED" ||
  echo "⚠ ENGINE DOMAIN COUPLING DETECTED"

[ "$MAIN_WORKSPACE_REFS" -eq 0 ] &&
  echo "✓ ROOT INTEGRATION NOT STARTED" ||
  echo "⚠ ROOT INTEGRATION DETECTED"


if \
  [ "$LIST_EXIT" -eq 0 ] && \
  [ "$DISCOVERED" -eq 5 ] && \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$HTTP_STATUS" = "200" ] && \
  [ "$RUNTIME_REGISTRY_CREATION" -eq 1 ] && \
  [ "$RUNTIME_SERVICE_CREATION" -eq 1 ] && \
  [ "$PROVIDER_RUNTIME_IMPORTS" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] && \
  [ "$MAIN_WORKSPACE_REFS" -eq 0 ]
then
  echo
  echo "========================================"
  echo "✓ PATCH000.54 SUCCESS"
  echo
  echo "WORKSPACE RUNTIME  : CREATED"
  echo "REGISTRY OWNERSHIP : DEFINED"
  echo "SERVICE OWNERSHIP  : DEFINED"
  echo "PROVIDER MIGRATION : NOT STARTED"
  echo "ENGINE INTEGRATION : NOT STARTED"
  echo "ROOT INTEGRATION   : NOT STARTED"
  echo "========================================"
fi

echo
echo "MODIFIED:"
echo "  src/shared/workspace/runtime"
echo "  src/shared/workspace/index.ts"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceProvider"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.55 — WORKSPACE PROVIDER RUNTIME MIGRATION"

echo
echo "Backup:"
echo "$BACKUP"

echo
echo "Logs:"
echo "$OUT"

echo "========================================"
echo " PATCH000.54 SELESAI"
echo "========================================"
