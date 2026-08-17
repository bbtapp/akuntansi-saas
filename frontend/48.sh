#!/usr/bin/env bash

set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.48 — WORKSPACE SERVICE FOUNDATION"
echo "========================================"

BACKUP=".patch-backups/PATCH000.48"
OUT="/tmp/patch00048"

rm -rf "$OUT"
mkdir -p "$OUT"
mkdir -p "$BACKUP/services"


echo
echo "[1/8] BASELINE"

npx tsc -b --pretty false \
  > "$OUT/tsc-before.log" 2>&1 || true

PRE_TSC_ERRORS=$(
  grep -c 'error TS' \
    "$OUT/tsc-before.log" || true
)

HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$HTTP_STATUS" ] ||
  HTTP_STATUS="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $HTTP_STATUS"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "✗ Baseline TypeScript is not clean."
  exit 1
fi


echo
echo "[2/8] BACKUP"

for file in \
  src/shared/workspace/services/WorkspaceService.ts \
  src/shared/workspace/services/index.ts
do
  if [ -f "$file" ]; then
    cp "$file" \
      "$BACKUP/services/$(basename "$file")"

    echo "✓ backup $file"
  fi
done


echo
echo "[3/8] CREATE WORKSPACE SERVICE"

cat > \
src/shared/workspace/services/WorkspaceService.ts <<'EOF'
import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

export class WorkspaceService {
  private activeWorkspaceId:
    WorkspaceId | null = null

  constructor(
    private readonly registry:
      WorkspaceRegistry,
  ) {}

  list(): readonly Workspace[] {
    return this.registry.list()
  }

  get(
    workspaceId: WorkspaceId,
  ): Workspace | undefined {
    return this.registry.get(
      workspaceId,
    )
  }

  getActive(): Workspace | null {
    if (!this.activeWorkspaceId) {
      return null
    }

    return (
      this.registry.get(
        this.activeWorkspaceId,
      ) ?? null
    )
  }

  select(
    workspaceId: WorkspaceId,
  ): Workspace {
    const workspace =
      this.registry.get(workspaceId)

    if (!workspace) {
      throw new Error(
        `Workspace not found: ${workspaceId}`,
      )
    }

    if (!workspace.enabled) {
      throw new Error(
        `Workspace disabled: ${workspaceId}`,
      )
    }

    this.activeWorkspaceId =
      workspaceId

    return workspace
  }

  clearSelection(): void {
    this.activeWorkspaceId = null
  }
}
EOF


cat > \
src/shared/workspace/services/index.ts <<'EOF'
export * from "./WorkspaceService"
EOF

echo "✓ WorkspaceService created"
echo "✓ service barrel created"


echo
echo "[4/8] SERVICE CONTRACT AUDIT"

cat \
  src/shared/workspace/services/WorkspaceService.ts

echo
echo "===== barrel ====="

cat src/shared/workspace/services/index.ts

SERVICE_EMPTY=$(
  find src/shared/workspace/services \
    -type f \
    \( -name '*.ts' -o -name '*.tsx' \) \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

echo
echo "Empty service files : $SERVICE_EMPTY"


echo
echo "[5/8] CREATE TEMPORARY SERVICE TEST"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-service.test.ts"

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

  return {
    registry,
    service:
      new WorkspaceService(registry),
  }
}

describe(
  "WorkspaceService",
  () => {
    it(
      "lists registered workspaces",
      () => {
        const {
          service,
        } = createService()

        expect(
          service.list(),
        ).toHaveLength(2)
      },
    )

    it(
      "gets workspace by id",
      () => {
        const {
          service,
        } = createService()

        expect(
          service.get("main")?.name,
        ).toBe("Main Workspace")
      },
    )

    it(
      "starts without active workspace",
      () => {
        const {
          service,
        } = createService()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "selects enabled workspace",
      () => {
        const {
          service,
        } = createService()

        service.select("main")

        expect(
          service.getActive()?.id,
        ).toBe("main")
      },
    )

    it(
      "rejects unknown workspace",
      () => {
        const {
          service,
        } = createService()

        expect(
          () =>
            service.select("unknown"),
        ).toThrow(
          "Workspace not found: unknown",
        )
      },
    )

    it(
      "rejects disabled workspace",
      () => {
        const {
          service,
        } = createService()

        expect(
          () =>
            service.select("disabled"),
        ).toThrow(
          "Workspace disabled: disabled",
        )
      },
    )

    it(
      "clears active workspace",
      () => {
        const {
          service,
        } = createService()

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

echo "✓ temporary WorkspaceService tests created"


echo
echo "[6/8] EXECUTE SERVICE TESTS"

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

if [ "$TEST_EXIT" -eq 0 ]; then
  echo "✓ WorkspaceService tests pass"
else
  echo "⚠ WorkspaceService tests failed"
fi


echo
echo "[7/8] TYPESCRIPT + BUILD + RUNTIME"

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

FINAL_HTTP_STATUS=$(
  curl -s -o /dev/null \
    -w '%{http_code}' \
    http://127.0.0.1:5173/dashboard \
    2>/dev/null || true
)

[ -n "$FINAL_HTTP_STATUS" ] ||
  FINAL_HTTP_STATUS="000"

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"
echo "Dev HTTP status   : $FINAL_HTTP_STATUS"


echo
echo "[8/8] ISOLATION + RESULT"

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

CONTRACT_EMPTY=$(
  find src/shared/workspace/contracts \
    -type f \
    -size 0 \
    | wc -l \
    | tr -d ' '
)

REGISTRY_EMPTY=$(
  find src/shared/workspace/registry \
    -type f \
    -size 0 \
    | wc -l \
    | tr -d ' '
)


echo
echo "========================================"
echo " PATCH000.48 RESULT"
echo "========================================"

echo "Pre TypeScript errors : $PRE_TSC_ERRORS"
echo "Test exit             : $TEST_EXIT"
echo "TypeScript errors     : $TSC_ERRORS"
echo "Build exit            : $BUILD_EXIT"
echo "Dev HTTP status       : $FINAL_HTTP_STATUS"
echo
echo "Empty contracts       : $CONTRACT_EMPTY"
echo "Empty registry        : $REGISTRY_EMPTY"
echo "Empty services        : $SERVICE_EMPTY"
echo "Engine domain imports : $ENGINE_DOMAIN_IMPORTS"

echo
echo "----------------------------------------"

[ "$TEST_EXIT" -eq 0 ] &&
  echo "✓ SERVICE TESTS PASS" ||
  echo "⚠ SERVICE TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] &&
  echo "✓ TYPESCRIPT CLEAN" ||
  echo "⚠ TYPESCRIPT DIRTY"

[ "$BUILD_EXIT" -eq 0 ] &&
  echo "✓ PRODUCTION BUILD CLEAN" ||
  echo "⚠ PRODUCTION BUILD FAILED"

[ "$FINAL_HTTP_STATUS" = "200" ] &&
  echo "✓ DEV RUNTIME HEALTHY" ||
  echo "⚠ DEV HTTP $FINAL_HTTP_STATUS"

[ "$SERVICE_EMPTY" -eq 0 ] &&
  echo "✓ WORKSPACE SERVICE IMPLEMENTED" ||
  echo "⚠ EMPTY WORKSPACE SERVICE REMAINS"

[ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ] &&
  echo "✓ WORKSPACE ENGINE STILL ISOLATED" ||
  echo "⚠ WORKSPACE ENGINE COUPLED"


echo
echo "DOMAIN STACK:"
echo
echo "Workspace contracts"
echo "       ↓"
echo "WorkspaceRegistry"
echo "       ↓"
echo "WorkspaceService"
echo
echo "WorkspaceService owns:"
echo "  list workspaces"
echo "  workspace lookup"
echo "  active selection"
echo "  unknown workspace guard"
echo "  disabled workspace guard"
echo "  selection clearing"

echo
echo "NOT MODIFIED:"
echo "  workspace config"
echo "  WorkspaceContext runtime"
echo "  WorkspaceProvider runtime"
echo "  useWorkspace"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  legacy workspace scaffolds"


if \
  [ "$TEST_EXIT" -eq 0 ] && \
  [ "$TSC_ERRORS" -eq 0 ] && \
  [ "$BUILD_EXIT" -eq 0 ] && \
  [ "$FINAL_HTTP_STATUS" = "200" ] && \
  [ "$CONTRACT_EMPTY" -eq 0 ] && \
  [ "$REGISTRY_EMPTY" -eq 0 ] && \
  [ "$SERVICE_EMPTY" -eq 0 ] && \
  [ "$ENGINE_DOMAIN_IMPORTS" -eq 0 ]
then

  echo
  echo "========================================"
  echo "✓ PATCH000.48 SUCCESS"
  echo
  echo "WORKSPACE CONTRACTS : READY"
  echo "WORKSPACE REGISTRY  : READY"
  echo "WORKSPACE SERVICE   : READY"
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
echo " PATCH000.48 SELESAI"
echo "========================================"
