#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.95 — WORKSPACE REACTIVE NOTIFICATION IMPLEMENTATION"
echo "========================================"

LOG_DIR="/tmp/patch00095"
BACKUP_DIR=".patch-backups/PATCH000.95"

REGISTRY="src/shared/workspace/registry/WorkspaceRegistry.ts"
SERVICE="src/shared/workspace/services/WorkspaceService.ts"
PROVIDER="src/shared/workspace/providers/WorkspaceProvider/WorkspaceProvider.tsx"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-reactive-notification-implementation.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"
mkdir -p "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit \
  > "$LOG_DIR/pre-tsc.log" 2>&1

PRE_TSC_EXIT=$?

if [ "$PRE_TSC_EXIT" -eq 0 ]; then
  PRE_TSC_ERRORS=0
else
  PRE_TSC_ERRORS="$(
    grep -c 'error TS' \
      "$LOG_DIR/pre-tsc.log" \
      || true
  )"
fi

DEV_HTTP="$(
  curl -s \
    -o /dev/null \
    -w '%{http_code}' \
    http://localhost:5173 \
    2>/dev/null \
    || true
)"

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $PRE_TSC_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

if [ "$PRE_TSC_ERRORS" -ne 0 ]; then
  echo "⚠ baseline TypeScript is not clean"
  exit 1
fi

echo
echo "[2/9] BACKUP"

cp "$REGISTRY" \
  "$BACKUP_DIR/WorkspaceRegistry.ts"

cp "$SERVICE" \
  "$BACKUP_DIR/WorkspaceService.ts"

cp "$PROVIDER" \
  "$BACKUP_DIR/WorkspaceProvider.tsx"

echo "✓ production files backed up"

echo
echo "[3/9] INSTALL REACTIVE NOTIFICATION"

cat > "$REGISTRY" <<'TS'
import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

type WorkspaceRegistryListener =
  () => void

function snapshotWorkspace(
  workspace: Workspace,
): Workspace {
  return Object.freeze({
    ...workspace,
  })
}

export class WorkspaceRegistry {
  private readonly workspaces =
    new Map<WorkspaceId, Workspace>()

  private readonly listeners =
    new Set<WorkspaceRegistryListener>()

  subscribe(
    listener: WorkspaceRegistryListener,
  ): () => void {
    this.listeners.add(listener)

    return () => {
      this.listeners.delete(listener)
    }
  }

  private notify(): void {
    for (const listener of this.listeners) {
      listener()
    }
  }

  register(
    workspace: Workspace,
  ): void {
    if (this.workspaces.has(workspace.id)) {
      throw new Error(
        `Workspace already registered: ${workspace.id}`,
      )
    }

    const snapshot =
      snapshotWorkspace(workspace)

    this.workspaces.set(
      snapshot.id,
      snapshot,
    )

    this.notify()
  }

  unregister(
    workspaceId: WorkspaceId,
  ): void {
    const removed =
      this.workspaces.delete(
        workspaceId,
      )

    if (removed) {
      this.notify()
    }
  }

  get(
    workspaceId: WorkspaceId,
  ): Workspace | undefined {
    const workspace =
      this.workspaces.get(
        workspaceId,
      )

    if (!workspace) {
      return undefined
    }

    return snapshotWorkspace(
      workspace,
    )
  }

  has(
    workspaceId: WorkspaceId,
  ): boolean {
    return this.workspaces.has(
      workspaceId,
    )
  }

  list(): readonly Workspace[] {
    return Array.from(
      this.workspaces.values(),
      workspace =>
        snapshotWorkspace(
          workspace,
        ),
    )
  }

  clear(): void {
    if (this.workspaces.size === 0) {
      return
    }

    this.workspaces.clear()
    this.notify()
  }
}
TS

cat > "$SERVICE" <<'TS'
import type {
  Workspace,
  WorkspaceId,
} from "../contracts"

import {
  WorkspaceRegistry,
} from "../registry"

type WorkspaceServiceListener =
  () => void

export class WorkspaceService {
  private activeWorkspaceId:
    WorkspaceId | null = null

  private readonly registry:
    WorkspaceRegistry

  private readonly listeners =
    new Set<WorkspaceServiceListener>()

  private revision = 0

  constructor(
    registry: WorkspaceRegistry,
  ) {
    this.registry = registry

    this.registry.subscribe(
      () => {
        this.publish()
      },
    )
  }

  subscribe(
    listener: WorkspaceServiceListener,
  ): () => void {
    this.listeners.add(listener)

    return () => {
      this.listeners.delete(listener)
    }
  }

  getSnapshot(): number {
    return this.revision
  }

  private publish(): void {
    this.revision += 1

    for (const listener of this.listeners) {
      listener()
    }
  }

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

    if (
      this.activeWorkspaceId ===
      workspaceId
    ) {
      return workspace
    }

    this.activeWorkspaceId =
      workspaceId

    this.publish()

    return workspace
  }

  clearSelection(): void {
    if (this.activeWorkspaceId === null) {
      return
    }

    this.activeWorkspaceId = null

    this.publish()
  }
}
TS

cat > "$PROVIDER" <<'TS'
import {
  useCallback,
  useMemo,
  useState,
  useSyncExternalStore,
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

  const subscribe =
    useCallback(
      (
        listener: () => void,
      ) =>
        service.subscribe(
          listener,
        ),
      [service],
    )

  const getSnapshot =
    useCallback(
      () =>
        service.getSnapshot(),
      [service],
    )

  const revision =
    useSyncExternalStore(
      subscribe,
      getSnapshot,
      getSnapshot,
    )

  const selectWorkspace =
    useCallback(
      (
        workspaceId: WorkspaceId,
      ) => {
        service.select(
          workspaceId,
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
        revision,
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

echo "✓ reactive notification installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

REGISTRY_SUBSCRIBE_REFS="$(
  grep -c 'subscribe(' \
    "$REGISTRY" \
    || true
)"

REGISTRY_NOTIFY_REFS="$(
  grep -c 'this.notify()' \
    "$REGISTRY" \
    || true
)"

SERVICE_SUBSCRIBE_REFS="$(
  grep -c 'subscribe(' \
    "$SERVICE" \
    || true
)"

SERVICE_PUBLISH_REFS="$(
  grep -c 'this.publish()' \
    "$SERVICE" \
    || true
)"

SNAPSHOT_REFS="$(
  grep -c 'getSnapshot' \
    "$SERVICE" \
    || true
)"

SYNC_STORE_REFS="$(
  grep -c 'useSyncExternalStore' \
    "$PROVIDER" \
    || true
)"

REVISION_SETTER_REFS="$(
  grep -c 'setRevision' \
    "$PROVIDER" \
    || true
)"

echo "Registry subscribe refs : $REGISTRY_SUBSCRIBE_REFS"
echo "Registry notify calls   : $REGISTRY_NOTIFY_REFS"
echo "Service subscribe refs  : $SERVICE_SUBSCRIBE_REFS"
echo "Service publish calls   : $SERVICE_PUBLISH_REFS"
echo "Service snapshot refs   : $SNAPSHOT_REFS"
echo "useSyncExternalStore    : $SYNC_STORE_REFS"
echo "setRevision refs        : $REVISION_SETTER_REFS"

echo
echo "[5/9] CREATE IMPLEMENTATION HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  describe,
  expect,
  it,
  vi,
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

function workspace(
  id: string,
  enabled = true,
): Workspace {
  return {
    id,
    name: `Workspace ${id}`,
    enabled,
  }
}

describe(
  "Workspace reactive notification implementation",
  () => {
    it(
      "registry notifies once when membership is added",
      () => {
        const registry =
          new WorkspaceRegistry()

        const listener = vi.fn()

        registry.subscribe(listener)

        registry.register(
          workspace("a"),
        )

        expect(listener)
          .toHaveBeenCalledTimes(1)
      },
    )

    it(
      "registry does not notify for rejected duplicate registration",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const listener = vi.fn()

        registry.subscribe(listener)

        expect(() =>
          registry.register(
            workspace("a"),
          ),
        ).toThrow()

        expect(listener)
          .not.toHaveBeenCalled()
      },
    )

    it(
      "registry notifies only when unregister changes membership",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const listener = vi.fn()

        registry.subscribe(listener)

        registry.unregister("missing")

        expect(listener)
          .not.toHaveBeenCalled()

        registry.unregister("a")

        expect(listener)
          .toHaveBeenCalledTimes(1)
      },
    )

    it(
      "registry clear notifies only when non empty",
      () => {
        const registry =
          new WorkspaceRegistry()

        const listener = vi.fn()

        registry.subscribe(listener)

        registry.clear()

        expect(listener)
          .not.toHaveBeenCalled()

        registry.register(
          workspace("a"),
        )

        listener.mockClear()

        registry.clear()

        expect(listener)
          .toHaveBeenCalledTimes(1)
      },
    )

    it(
      "service forwards registry membership notification",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        const listener = vi.fn()

        service.subscribe(listener)

        const before =
          service.getSnapshot()

        registry.register(
          workspace("a"),
        )

        expect(listener)
          .toHaveBeenCalledTimes(1)

        expect(
          service.getSnapshot(),
        ).toBe(before + 1)
      },
    )

    it(
      "service selection notifies only when active ID changes",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        registry.register(
          workspace("b"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        const listener = vi.fn()

        service.subscribe(listener)

        service.select("a")

        expect(listener)
          .toHaveBeenCalledTimes(1)

        const selectedRevision =
          service.getSnapshot()

        service.select("a")

        expect(listener)
          .toHaveBeenCalledTimes(1)

        expect(
          service.getSnapshot(),
        ).toBe(selectedRevision)

        service.select("b")

        expect(listener)
          .toHaveBeenCalledTimes(2)
      },
    )

    it(
      "failed selection does not publish notification",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        registry.register(
          workspace(
            "disabled",
            false,
          ),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        service.select("a")

        const listener = vi.fn()

        service.subscribe(listener)

        const before =
          service.getSnapshot()

        expect(() =>
          service.select(
            "missing",
          ),
        ).toThrow()

        expect(() =>
          service.select(
            "disabled",
          ),
        ).toThrow()

        expect(listener)
          .not.toHaveBeenCalled()

        expect(
          service.getSnapshot(),
        ).toBe(before)
      },
    )

    it(
      "clearSelection publishes only when selection exists",
      () => {
        const registry =
          new WorkspaceRegistry()

        registry.register(
          workspace("a"),
        )

        const service =
          new WorkspaceService(
            registry,
          )

        service.select("a")

        const listener = vi.fn()

        service.subscribe(listener)

        service.clearSelection()

        expect(listener)
          .toHaveBeenCalledTimes(1)

        const clearedRevision =
          service.getSnapshot()

        service.clearSelection()

        expect(listener)
          .toHaveBeenCalledTimes(1)

        expect(
          service.getSnapshot(),
        ).toBe(clearedRevision)
      },
    )

    it(
      "unsubscribe prevents future notifications",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        const listener = vi.fn()

        const unsubscribe =
          service.subscribe(
            listener,
          )

        registry.register(
          workspace("a"),
        )

        expect(listener)
          .toHaveBeenCalledTimes(1)

        unsubscribe()

        registry.register(
          workspace("b"),
        )

        expect(listener)
          .toHaveBeenCalledTimes(1)
      },
    )

    it(
      "service snapshot token is stable until semantic state changes",
      () => {
        const registry =
          new WorkspaceRegistry()

        const service =
          new WorkspaceService(
            registry,
          )

        const first =
          service.getSnapshot()

        const second =
          service.getSnapshot()

        expect(second).toBe(first)

        registry.unregister(
          "missing",
        )

        expect(
          service.getSnapshot(),
        ).toBe(first)

        service.clearSelection()

        expect(
          service.getSnapshot(),
        ).toBe(first)

        registry.register(
          workspace("a"),
        )

        const changed =
          service.getSnapshot()

        expect(changed)
          .toBe(first + 1)

        expect(
          service.getSnapshot(),
        ).toBe(changed)
      },
    )
  },
)
TS

echo "✓ implementation harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT="$(
  grep -c \
    'workspace-reactive-notification-implementation.test.ts >' \
    "$LOG_DIR/vitest-list.log" \
    || true
)"

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$LOG_DIR/vitest.log"

VITEST_EXIT="${PIPESTATUS[0]}"

echo
echo "Vitest exit : $VITEST_EXIT"

rm -f "$TEST_FILE"

echo "✓ temporary implementation harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

if [ "$TSC_EXIT" -eq 0 ]; then
  TSC_ERRORS=0
else
  TSC_ERRORS="$(
    grep -c 'error TS' \
      "$LOG_DIR/tsc.log" \
      || true
  )"
fi

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + REACTIVE GATES"

RUNTIME_CREATIONS="$(
  grep -R \
    'new WorkspaceRuntime(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

REGISTRY_CREATIONS="$(
  grep -R \
    'new WorkspaceRegistry(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

SERVICE_CREATIONS="$(
  grep -R \
    'new WorkspaceService(' \
    src/shared/workspace \
    --include='*.ts' \
    --include='*.tsx' \
    | wc -l
)"

ENGINE_OWNER_RESET_REFS="$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" \
    || true
)"

ROOT_DOMAIN_CONSTRUCTION="$(
  grep -c \
    -E 'new Workspace(Runtime|Registry|Service)' \
    "$ROOT" \
    || true
)"

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

SUCCESS=1

[ "$LIST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TEST_COUNT" -eq 10 ] || SUCCESS=0
[ "$VITEST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TSC_ERRORS" -eq 0 ] || SUCCESS=0
[ "$BUILD_EXIT" -eq 0 ] || SUCCESS=0

[ "$RUNTIME_CREATIONS" -eq 1 ] \
  || SUCCESS=0

[ "$REGISTRY_CREATIONS" -eq 1 ] \
  || SUCCESS=0

[ "$SERVICE_CREATIONS" -eq 1 ] \
  || SUCCESS=0

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] \
  || SUCCESS=0

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] \
  || SUCCESS=0

[ "$REGISTRY_SUBSCRIBE_REFS" -ge 1 ] \
  || SUCCESS=0

[ "$SERVICE_SUBSCRIBE_REFS" -ge 1 ] \
  || SUCCESS=0

[ "$SNAPSHOT_REFS" -ge 1 ] \
  || SUCCESS=0

[ "$SYNC_STORE_REFS" -ge 1 ] \
  || SUCCESS=0

[ "$REVISION_SETTER_REFS" -eq 0 ] \
  || SUCCESS=0

echo
echo "========================================"
echo " PATCH000.95 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $PRE_TSC_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Registry subscribe refs   : $REGISTRY_SUBSCRIBE_REFS"
echo "Registry notify calls     : $REGISTRY_NOTIFY_REFS"
echo "Service subscribe refs    : $SERVICE_SUBSCRIBE_REFS"
echo "Service publish calls     : $SERVICE_PUBLISH_REFS"
echo "Service snapshot refs     : $SNAPSHOT_REFS"
echo "useSyncExternalStore refs : $SYNC_STORE_REFS"
echo "setRevision refs          : $REVISION_SETTER_REFS"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_OWNER_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

[ "$LIST_EXIT" -eq 0 ] \
  && echo "✓ TEST DISCOVERY PASS" \
  || echo "⚠ TEST DISCOVERY FAILED"

[ "$TEST_COUNT" -eq 10 ] \
  && echo "✓ 10 NOTIFICATION TESTS DISCOVERED" \
  || echo "⚠ EXPECTED 10 TESTS"

[ "$VITEST_EXIT" -eq 0 ] \
  && echo "✓ REACTIVE NOTIFICATION TESTS PASS" \
  || echo "⚠ REACTIVE NOTIFICATION TESTS FAILED"

[ "$TSC_ERRORS" -eq 0 ] \
  && echo "✓ TYPESCRIPT CLEAN" \
  || echo "⚠ TYPESCRIPT ERRORS"

[ "$BUILD_EXIT" -eq 0 ] \
  && echo "✓ PRODUCTION BUILD CLEAN" \
  || echo "⚠ PRODUCTION BUILD FAILED"

[ "$DEV_HTTP" = "200" ] \
  && echo "✓ DEV HTTP 200" \
  || echo "⚠ DEV HTTP $DEV_HTTP"

[ "$RUNTIME_CREATIONS" -eq 1 ] \
  && echo "✓ SINGLE RUNTIME CONSTRUCTION PATH" \
  || echo "⚠ RUNTIME CONSTRUCTION DRIFT"

[ "$ENGINE_OWNER_RESET_REFS" -eq 0 ] \
  && echo "✓ ENGINE PRESERVES SHARED OWNER" \
  || echo "⚠ ENGINE RESETS SHARED OWNER"

[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] \
  && echo "✓ ROOT OWNERSHIP CLEAN" \
  || echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"

[ "$SYNC_STORE_REFS" -ge 1 ] \
  && echo "✓ PROVIDER USES EXTERNAL STORE" \
  || echo "⚠ PROVIDER EXTERNAL STORE ABSENT"

[ "$REVISION_SETTER_REFS" -eq 0 ] \
  && echo "✓ LOCAL REVISION TRIGGER REMOVED" \
  || echo "⚠ LOCAL REVISION TRIGGER REMAINS"

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH000.95 SUCCESS"
else
  echo "⚠ PATCH000.95 FAILED"
fi

echo
echo "REGISTRY NOTIFY    : INSTALLED"
echo "SERVICE AGGREGATOR : INSTALLED"
echo "SNAPSHOT TOKEN     : STABLE REVISION"
echo "PROVIDER SUBSCRIBE : INSTALLED"
echo "REACT STORE        : useSyncExternalStore"
echo "LOCAL REVISION     : REMOVED"
echo "NO-OP NOTIFY       : SUPPRESSED"
echo "FAILED OP NOTIFY   : SUPPRESSED"
echo "SNAPSHOT FREEZE    : PRESERVED"
echo "========================================"

echo
echo "MODIFIED:"
echo "  $REGISTRY"
echo "  $SERVICE"
echo "  $PROVIDER"

echo
echo "NOT MODIFIED:"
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
echo "PATCH000.96 — WORKSPACE REACTIVE NOTIFICATION LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.95 SELESAI"
echo "========================================"
