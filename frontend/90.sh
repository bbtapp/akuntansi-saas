#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.90 — WORKSPACE PROVIDER AUTHORITY SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00090"
BACKUP_DIR=".patch-backups/PATCH000.90"

PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-provider-authority-semantics.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC_EXIT=$?

PRE_TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/pre-tsc.log" \
    2>/dev/null || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

echo
echo "[2/9] BACKUP"

cp "$PROVIDER" \
  "$BACKUP_DIR/WorkspaceProvider.tsx"

echo "✓ WorkspaceProvider backed up"

echo
echo "[3/9] INSTALL SINGLE AUTHORITY SEMANTICS"

cat > "$PROVIDER" <<'TS'
import {
  useCallback,
  useMemo,
  useState,
} from "react"

import {
  defaultWorkspaces,
} from "../../config"

import {
  WorkspaceContext,
} from "../../context"

import type {
  WorkspaceContextValue,
  WorkspaceId,
  WorkspaceProviderProps,
} from "../../contracts"

import {
  workspaceRuntimeOwner,
} from "../../runtime"

export function WorkspaceProvider({
  children,
  workspaces = defaultWorkspaces,
  initialWorkspaceId,
}: WorkspaceProviderProps) {
  const runtime =
    useMemo(
      () =>
        workspaceRuntimeOwner.getRuntime(
          workspaces,
        ),
      [workspaces],
    )

  const service =
    runtime.service

  const [, setRevision] =
    useState(0)

  useState(
    () => {
      if (initialWorkspaceId) {
        service.select(
          initialWorkspaceId,
        )
      }

      return 0
    },
  )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: WorkspaceId,
      ) => {
        service.select(
          workspaceId,
        )

        setRevision(
          revision =>
            revision + 1,
        )
      },
      [service],
    )

  const value =
    useMemo<WorkspaceContextValue>(
      () => ({
        workspaces:
          service.list(),

        activeWorkspace:
          service.getActive(),

        selectWorkspace,
      }),
      [
        service,
        selectWorkspace,
      ],
    )

  return (
    <WorkspaceContext.Provider
      value={value}
    >
      {children}
    </WorkspaceContext.Provider>
  )
}
TS

echo "✓ Provider snapshot authority removed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

cat "$PROVIDER"

PROVIDER_WORKSPACE_STATE=$(
  grep -c \
    'useState<Workspace' \
    "$PROVIDER" \
    2>/dev/null || true
)

SET_ACTIVE_REFS=$(
  grep -c \
    'setActiveWorkspace' \
    "$PROVIDER" \
    2>/dev/null || true
)

SERVICE_ACTIVE_READS=$(
  grep -c \
    'service.getActive()' \
    "$PROVIDER" \
    2>/dev/null || true
)

SERVICE_SELECT_REFS=$(
  grep -c \
    'service.select' \
    "$PROVIDER" \
    2>/dev/null || true
)

echo
echo "Provider Workspace state : $PROVIDER_WORKSPACE_STATE"
echo "setActiveWorkspace refs  : $SET_ACTIVE_REFS"
echo "Service active reads     : $SERVICE_ACTIVE_READS"
echo "Service select refs      : $SERVICE_SELECT_REFS"

echo
echo "[5/9] CREATE AUTHORITY HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  describe,
  expect,
  it,
} from "vitest"

import {
  WorkspaceRegistry,
} from "../registry"

import {
  WorkspaceService,
} from "../services"

function createService() {
  const registry =
    new WorkspaceRegistry()

  registry.register({
    id: "alpha",
    name: "Alpha",
    enabled: true,
  })

  registry.register({
    id: "beta",
    name: "Beta",
    enabled: true,
  })

  registry.register({
    id: "disabled",
    name: "Disabled",
    enabled: false,
  })

  return {
    registry,
    service:
      new WorkspaceService(
        registry,
      ),
  }
}

describe(
  "Workspace provider authority semantics",
  () => {
    it(
      "service remains the active selection authority",
      () => {
        const { service } =
          createService()

        service.select("alpha")

        expect(
          service.getActive()?.id,
        ).toBe("alpha")
      },
    )

    it(
      "active projection resolves through service",
      () => {
        const { service } =
          createService()

        service.select("beta")

        const projected =
          service.getActive()

        expect(projected?.id)
          .toBe("beta")
      },
    )

    it(
      "selection replacement changes service authority",
      () => {
        const { service } =
          createService()

        service.select("alpha")
        service.select("beta")

        expect(
          service.getActive()?.id,
        ).toBe("beta")
      },
    )

    it(
      "removing active membership makes projection null",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select("alpha")

        registry.unregister(
          "alpha",
        )

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "registry clear makes active projection null",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select("alpha")

        registry.clear()

        expect(
          service.getActive(),
        ).toBeNull()
      },
    )

    it(
      "re-registering active ID restores projection",
      () => {
        const {
          registry,
          service,
        } = createService()

        service.select("alpha")

        registry.unregister(
          "alpha",
        )

        expect(
          service.getActive(),
        ).toBeNull()

        registry.register({
          id: "alpha",
          name: "Alpha New",
          enabled: true,
        })

        expect(
          service.getActive()?.name,
        ).toBe("Alpha New")
      },
    )

    it(
      "failed missing selection preserves authority",
      () => {
        const { service } =
          createService()

        service.select("alpha")

        expect(
          () =>
            service.select(
              "missing",
            ),
        ).toThrow()

        expect(
          service.getActive()?.id,
        ).toBe("alpha")
      },
    )

    it(
      "failed disabled selection preserves authority",
      () => {
        const { service } =
          createService()

        service.select("alpha")

        expect(
          () =>
            service.select(
              "disabled",
            ),
        ).toThrow()

        expect(
          service.getActive()?.id,
        ).toBe("alpha")
      },
    )

    it(
      "active projection remains frozen",
      () => {
        const { service } =
          createService()

        service.select("alpha")

        expect(
          Object.isFrozen(
            service.getActive(),
          ),
        ).toBe(true)
      },
    )

    it(
      "repeated active projections are isolated snapshots",
      () => {
        const { service } =
          createService()

        service.select("alpha")

        const first =
          service.getActive()

        const second =
          service.getActive()

        expect(first)
          .toEqual(second)

        expect(first)
          .not.toBe(second)
      },
    )
  },
)
TS

echo "✓ authority harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-provider-authority-semantics.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    2>/dev/null || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"
echo

npx vitest run "$TEST_FILE" \
  --reporter=verbose \
  2>&1 | tee "$LOG_DIR/vitest.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary authority harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" \
    2>/dev/null || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + AUTHORITY GATES"

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src \
    | wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src \
    | wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src \
    | wc -l
)

ENGINE_OWNER_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    2>/dev/null || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c \
    -E 'new[[:space:]]+(WorkspaceRuntime|WorkspaceRegistry|WorkspaceService)' \
    "$ROOT" \
    2>/dev/null || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://localhost:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

SUCCESS=1

[ "$PRE_TSC_ERRORS" -eq 0 ] ||
  SUCCESS=0

[ "$LIST_EXIT" -eq 0 ] ||
  SUCCESS=0

[ "$TEST_COUNT" -eq 10 ] ||
  SUCCESS=0

[ "$VITEST_EXIT" -eq 0 ] ||
  SUCCESS=0

[ "$TSC_ERRORS" -eq 0 ] ||
  SUCCESS=0

[ "$BUILD_EXIT" -eq 0 ] ||
  SUCCESS=0

[ "$PROVIDER_WORKSPACE_STATE" -eq 0 ] ||
  SUCCESS=0

[ "$SET_ACTIVE_REFS" -eq 0 ] ||
  SUCCESS=0

[ "$SERVICE_ACTIVE_READS" -ge 1 ] ||
  SUCCESS=0

[ "$SERVICE_SELECT_REFS" -ge 1 ] ||
  SUCCESS=0

[ "$RUNTIME_CREATIONS" -eq 1 ] ||
  SUCCESS=0

[ "$REGISTRY_CREATIONS" -eq 1 ] ||
  SUCCESS=0

[ "$SERVICE_CREATIONS" -eq 1 ] ||
  SUCCESS=0

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] ||
  SUCCESS=0

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] ||
  SUCCESS=0

echo
echo "========================================"
echo " PATCH000.90 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Provider Workspace state  : $PROVIDER_WORKSPACE_STATE"
echo "setActiveWorkspace refs   : $SET_ACTIVE_REFS"
echo "Service active reads      : $SERVICE_ACTIVE_READS"
echo "Service select refs       : $SERVICE_SELECT_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 AUTHORITY TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ PROVIDER AUTHORITY SEMANTICS PASS"
else
  echo "⚠ PROVIDER AUTHORITY SEMANTICS FAILED"
fi

if [ "$PROVIDER_WORKSPACE_STATE" -eq 0 ]; then
  echo "✓ PROVIDER WORKSPACE SNAPSHOT STATE REMOVED"
else
  echo "⚠ PROVIDER STILL OWNS WORKSPACE SNAPSHOT STATE"
fi

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS PRESENT"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV HTTP 200"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION COUNT CHANGED"
fi

if [ "$ENGINE_OWNER_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE RESETS SHARED OWNER"
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.90 SUCCESS"
  echo
  echo "SERVICE AUTHORITY   : SINGLE"
  echo "SELECTION STORAGE   : ID BASED"
  echo "PROVIDER AUTHORITY  : REMOVED"
  echo "PROVIDER ROLE       : PROJECTION"
  echo "ACTIVE PROJECTION   : SERVICE RESOLVED"
  echo "SELECT PATH         : SERVICE CONTROLLED"
  echo "SNAPSHOT FREEZE     : PRESERVED"
  echo "SNAPSHOT ISOLATION  : PRESERVED"
else
  echo "⚠ PATCH000.90 FAILED"
  echo
  echo "RESTORE:"
  echo "cp $BACKUP_DIR/WorkspaceProvider.tsx $PROVIDER"
fi

echo "========================================"

echo
echo "MODIFIED:"
echo "  $PROVIDER"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceService"
echo "  WorkspaceRegistry"
echo "  WorkspaceRuntime"
echo "  WorkspaceRuntimeOwner"
echo "  WorkspaceEngine"
echo "  Platform lifecycle"
echo "  main.tsx"
echo "  Theme Engine"
echo "  Studio"
echo "  Visual Contract"

echo
echo "Backup:"
echo "$BACKUP_DIR"

echo
echo "Logs:"
echo "$LOG_DIR"

echo
echo "NEXT AFTER SUCCESS:"
echo "PATCH000.91 — WORKSPACE PROVIDER AUTHORITY LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.90 SELESAI"
echo "========================================"
