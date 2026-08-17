#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH000.76 — WORKSPACE RUNTIME CONSTRUCTION COMMIT SEMANTICS"
echo "========================================"

LOG_DIR="/tmp/patch00076"
BACKUP_DIR=".patch-backups/PATCH000.76"

OWNER="src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
ENGINE="src/shared/platform/engines/workspace/WorkspaceEngine.ts"
ROOT="src/main.tsx"

TEST_DIR="src/shared/workspace/__tests__"
TEST_FILE="$TEST_DIR/workspace-runtime-construction-commit-semantics.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR"
mkdir -p "$BACKUP_DIR"
mkdir -p "$TEST_DIR"

cleanup() {
  rm -f "$TEST_FILE"
}

trap cleanup EXIT

echo
echo "[1/9] BASELINE"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc-pre.log" 2>&1

TSC_PRE_EXIT=$?

TSC_PRE_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc-pre.log" || true
)

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

echo "TypeScript errors : $TSC_PRE_ERRORS"
echo "Dev HTTP status   : $DEV_HTTP"

if [ "$TSC_PRE_ERRORS" -ne 0 ]; then
  echo
  echo "⚠ BASELINE TYPESCRIPT NOT CLEAN"
  echo "PATCH ABORTED"
  exit 1
fi

echo
echo "[2/9] BACKUP"

cp "$OWNER" \
  "$BACKUP_DIR/WorkspaceRuntimeOwner.ts"

echo "✓ WorkspaceRuntimeOwner backed up"

echo
echo "[3/9] INSTALL ATOMIC COMMIT SEMANTICS"

python3 <<'PY'
from pathlib import Path

path = Path(
    "src/shared/workspace/runtime/WorkspaceRuntimeOwner.ts"
)

text = path.read_text()

old = """    this.configuration =
      workspaces.map(
        workspace => ({
          ...workspace,
        }),
      )

    this.runtime =
      new WorkspaceRuntime(
        workspaces,
      )

    return this.runtime
"""

new = """    const configuration =
      workspaces.map(
        workspace => ({
          ...workspace,
        }),
      )

    const runtime =
      new WorkspaceRuntime(
        workspaces,
      )

    this.configuration =
      configuration

    this.runtime =
      runtime

    return runtime
"""

if old not in text:
    raise SystemExit(
        "Expected construction block not found"
    )

path.write_text(
    text.replace(
        old,
        new,
        1,
    )
)
PY

echo "✓ atomic commit semantics installed"

echo
echo "[4/9] SOURCE CONTRACT AUDIT"

sed -n '1,260p' "$OWNER"

CONFIG_PREP_LINE=$(
  grep -n \
    'const configuration =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

RUNTIME_CONSTRUCTION_LINE=$(
  grep -n \
    'new WorkspaceRuntime' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

CONFIG_COMMIT_LINE=$(
  grep -n \
    'this.configuration =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

RUNTIME_COMMIT_LINE=$(
  grep -n \
    'this.runtime =' \
    "$OWNER" |
  head -1 |
  cut -d: -f1 || true
)

echo
echo "Configuration prepare line : ${CONFIG_PREP_LINE:-NONE}"
echo "Runtime construction line  : ${RUNTIME_CONSTRUCTION_LINE:-NONE}"
echo "Configuration commit line  : ${CONFIG_COMMIT_LINE:-NONE}"
echo "Runtime commit line        : ${RUNTIME_COMMIT_LINE:-NONE}"

ORDER_OK=0

if
  [ -n "$CONFIG_PREP_LINE" ] &&
  [ -n "$RUNTIME_CONSTRUCTION_LINE" ] &&
  [ -n "$CONFIG_COMMIT_LINE" ] &&
  [ -n "$RUNTIME_COMMIT_LINE" ] &&
  [ "$CONFIG_PREP_LINE" -lt "$RUNTIME_CONSTRUCTION_LINE" ] &&
  [ "$RUNTIME_CONSTRUCTION_LINE" -lt "$CONFIG_COMMIT_LINE" ] &&
  [ "$CONFIG_COMMIT_LINE" -lt "$RUNTIME_COMMIT_LINE" ]
then
  ORDER_OK=1
fi

if [ "$ORDER_OK" -eq 1 ]; then
  echo "✓ ATOMIC COMMIT ORDER VERIFIED"
else
  echo "⚠ ATOMIC COMMIT ORDER NOT VERIFIED"
fi

echo
echo "[5/9] CREATE COMMIT SEMANTICS HARNESS"

cat > "$TEST_FILE" <<'TEST'
import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import type {
  Workspace,
} from "../contracts"

import {
  WorkspaceRuntimeOwner,
} from "../runtime"

const alpha: Workspace = {
  id: "alpha",
  name: "Alpha",
  enabled: true,
}

const beta: Workspace = {
  id: "beta",
  name: "Beta",
  enabled: true,
}

const gamma: Workspace = {
  id: "gamma",
  name: "Gamma",
  enabled: true,
}

const valid:
  readonly Workspace[] = [
    alpha,
    beta,
  ]

const reordered:
  readonly Workspace[] = [
    {
      ...beta,
    },
    {
      ...alpha,
    },
  ]

const duplicate:
  readonly Workspace[] = [
    alpha,
    {
      id: "alpha",
      name: "Duplicate Alpha",
      enabled: true,
    },
  ]

const conflict:
  readonly Workspace[] = [
    alpha,
    gamma,
  ]

describe(
  "Workspace runtime construction commit semantics",
  () => {
    let owner:
      WorkspaceRuntimeOwner

    beforeEach(() => {
      owner =
        new WorkspaceRuntimeOwner()
    })

    afterEach(() => {
      owner.reset()
    })

    it(
      "does not publish runtime after failed construction",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow(
          "Workspace already registered: alpha",
        )

        expect(
          owner.peek(),
        ).toBeNull()
      },
    )

    it(
      "valid construction succeeds immediately after failure",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow()

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "failed construction does not poison later canonical identity",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow()

        const canonical =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.getRuntime(
            reordered,
          ),
        ).toBe(canonical)
      },
    )

    it(
      "successful construction establishes canonical runtime",
      () => {
        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.peek(),
        ).toBe(runtime)

        expect(
          runtime.service
            .list()
            .map(
              workspace =>
                workspace.id,
            ),
        ).toEqual([
          "alpha",
          "beta",
        ])
      },
    )

    it(
      "reordered equivalent configuration reuses canonical runtime",
      () => {
        const first =
          owner.getRuntime(
            valid,
          )

        const second =
          owner.getRuntime(
            reordered,
          )

        expect(second).toBe(first)
      },
    )

    it(
      "later conflicting configuration preserves canonical runtime",
      () => {
        const canonical =
          owner.getRuntime(
            valid,
          )

        expect(
          () =>
            owner.getRuntime(
              conflict,
            ),
        ).toThrow(
          "Workspace runtime configuration conflict",
        )

        expect(
          owner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "canonical selection survives rejected conflict",
      () => {
        const canonical =
          owner.getRuntime(
            valid,
          )

        canonical.service.select(
          "beta",
        )

        expect(
          () =>
            owner.getRuntime(
              conflict,
            ),
        ).toThrow()

        expect(
          canonical.service
            .getActive()
            ?.id,
        ).toBe("beta")

        expect(
          owner.peek(),
        ).toBe(canonical)
      },
    )

    it(
      "repeated failed constructions leave owner recoverable",
      () => {
        for (
          let attempt = 0;
          attempt < 3;
          attempt += 1
        ) {
          expect(
            () =>
              owner.getRuntime(
                duplicate,
              ),
          ).toThrow()

          expect(
            owner.peek(),
          ).toBeNull()
        }

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.peek(),
        ).toBe(runtime)
      },
    )

    it(
      "reset releases successful canonical runtime",
      () => {
        const first =
          owner.getRuntime(
            valid,
          )

        owner.reset()

        expect(
          owner.peek(),
        ).toBeNull()

        const second =
          owner.getRuntime(
            valid,
          )

        expect(second).not.toBe(first)
      },
    )

    it(
      "failed construction followed by reset remains clean",
      () => {
        expect(
          () =>
            owner.getRuntime(
              duplicate,
            ),
        ).toThrow()

        owner.reset()

        expect(
          owner.peek(),
        ).toBeNull()

        const runtime =
          owner.getRuntime(
            valid,
          )

        expect(
          owner.peek(),
        ).toBe(runtime)
      },
    )
  },
)
TEST

echo "✓ commit semantics harness created"

echo
echo "[6/9] TEST DISCOVERY + EXECUTION"

npx vitest list "$TEST_FILE" \
  > "$LOG_DIR/vitest-list.log" 2>&1

LIST_EXIT=$?

cat "$LOG_DIR/vitest-list.log"

TEST_COUNT=$(
  grep -c \
    'workspace-runtime-construction-commit-semantics.test.ts' \
    "$LOG_DIR/vitest-list.log" || true
)

echo
echo "Vitest list exit : $LIST_EXIT"
echo "Tests discovered : $TEST_COUNT"
echo

npx vitest run "$TEST_FILE" \
  --environment node \
  --reporter verbose \
  2>&1 |
  tee "$LOG_DIR/vitest.log"

VITEST_EXIT=${PIPESTATUS[0]}

echo
echo "Vitest exit : $VITEST_EXIT"

cleanup
trap - EXIT

echo "✓ temporary commit harness removed"

echo
echo "[7/9] TYPESCRIPT + BUILD"

npx tsc --noEmit --pretty false \
  > "$LOG_DIR/tsc.log" 2>&1

TSC_EXIT=$?

TSC_ERRORS=$(
  grep -c "error TS" \
    "$LOG_DIR/tsc.log" || true
)

npm run build \
  > "$LOG_DIR/build.log" 2>&1

BUILD_EXIT=$?

echo "TypeScript errors : $TSC_ERRORS"
echo "Build exit        : $BUILD_EXIT"

echo
echo "[8/9] OWNERSHIP + RUNTIME GATES"

DEV_HTTP=$(
  curl -s \
    -o /dev/null \
    -w "%{http_code}" \
    http://127.0.0.1:5173 \
    2>/dev/null || true
)

[ -n "$DEV_HTTP" ] || DEV_HTTP="000"

RUNTIME_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRuntime[[:space:]]*\(' \
    src |
  wc -l
)

REGISTRY_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceRegistry[[:space:]]*\(' \
    src |
  wc -l
)

SERVICE_CREATIONS=$(
  grep -R \
    --include='*.ts' \
    --include='*.tsx' \
    -E 'new[[:space:]]+WorkspaceService[[:space:]]*\(' \
    src |
  wc -l
)

ENGINE_RESET_REFS=$(
  grep -c \
    'workspaceRuntimeOwner.reset' \
    "$ENGINE" || true
)

ROOT_DOMAIN_CONSTRUCTION=$(
  grep -c \
    'new WorkspaceRuntime\|new WorkspaceRegistry\|new WorkspaceService' \
    "$ROOT" || true
)

echo "Dev HTTP status          : $DEV_HTTP"
echo "Runtime creations total  : $RUNTIME_CREATIONS"
echo "Registry creations total : $REGISTRY_CREATIONS"
echo "Service creations total  : $SERVICE_CREATIONS"
echo "Engine owner reset refs  : $ENGINE_RESET_REFS"
echo "Root domain construction : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "[9/9] RESULT"

echo
echo "========================================"
echo " PATCH000.76 RESULT"
echo "========================================"

echo "Pre TypeScript errors     : $TSC_PRE_ERRORS"
echo "Test discovery exit       : $LIST_EXIT"
echo "Tests discovered          : $TEST_COUNT"
echo "Test execution exit       : $VITEST_EXIT"
echo "TypeScript errors         : $TSC_ERRORS"
echo "Build exit                : $BUILD_EXIT"
echo "Dev HTTP status           : $DEV_HTTP"

echo
echo "Configuration prepare line: ${CONFIG_PREP_LINE:-NONE}"
echo "Runtime construction line : ${RUNTIME_CONSTRUCTION_LINE:-NONE}"
echo "Configuration commit line : ${CONFIG_COMMIT_LINE:-NONE}"
echo "Runtime commit line       : ${RUNTIME_COMMIT_LINE:-NONE}"

echo
echo "Runtime creations total   : $RUNTIME_CREATIONS"
echo "Registry creations total  : $REGISTRY_CREATIONS"
echo "Service creations total   : $SERVICE_CREATIONS"
echo "Engine owner reset refs   : $ENGINE_RESET_REFS"
echo "Root domain construction  : $ROOT_DOMAIN_CONSTRUCTION"

echo
echo "----------------------------------------"

if [ "$ORDER_OK" -eq 1 ]; then
  echo "✓ ATOMIC COMMIT ORDER VERIFIED"
else
  echo "⚠ ATOMIC COMMIT ORDER FAILED"
fi

if [ "$LIST_EXIT" -eq 0 ]; then
  echo "✓ TEST DISCOVERY PASS"
else
  echo "⚠ TEST DISCOVERY FAILED"
fi

if [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 COMMIT TESTS DISCOVERED"
else
  echo "⚠ EXPECTED 10 TESTS, FOUND $TEST_COUNT"
fi

if [ "$VITEST_EXIT" -eq 0 ]; then
  echo "✓ COMMIT SEMANTICS TESTS PASS"
else
  echo "⚠ COMMIT SEMANTICS TESTS FAILED"
fi

if [ "$TSC_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT ERRORS"
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
fi

if [ "$DEV_HTTP" = "200" ]; then
  echo "✓ DEV RUNTIME HEALTHY"
else
  echo "⚠ DEV HTTP $DEV_HTTP"
fi

if [ "$RUNTIME_CREATIONS" -eq 1 ]; then
  echo "✓ SINGLE RUNTIME CONSTRUCTION PATH"
else
  echo "⚠ RUNTIME CONSTRUCTION PATH CHANGED"
fi

if [ "$ENGINE_RESET_REFS" -eq 0 ]; then
  echo "✓ ENGINE PRESERVES SHARED OWNER"
else
  echo "⚠ ENGINE OWNER RESET DETECTED"
fi

if [ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ]; then
  echo "✓ ROOT OWNERSHIP CLEAN"
else
  echo "⚠ ROOT DOMAIN CONSTRUCTION DETECTED"
fi

echo

SUCCESS=1

[ "$ORDER_OK" -eq 1 ] || SUCCESS=0
[ "$LIST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TEST_COUNT" -eq 10 ] || SUCCESS=0
[ "$VITEST_EXIT" -eq 0 ] || SUCCESS=0
[ "$TSC_ERRORS" -eq 0 ] || SUCCESS=0
[ "$BUILD_EXIT" -eq 0 ] || SUCCESS=0
[ "$RUNTIME_CREATIONS" -eq 1 ] || SUCCESS=0
[ "$ENGINE_RESET_REFS" -eq 0 ] || SUCCESS=0
[ "$ROOT_DOMAIN_CONSTRUCTION" -eq 0 ] || SUCCESS=0

if [ "$SUCCESS" -eq 1 ]; then
  echo "========================================"
  echo "✓ PATCH000.76 SUCCESS"
  echo
  echo "CONSTRUCTION      : PREPARE THEN BUILD"
  echo "CONFIG COMMIT     : AFTER BUILD SUCCESS"
  echo "RUNTIME COMMIT    : AFTER BUILD SUCCESS"
  echo "FAILED BUILD      : OWNER UNCHANGED"
  echo "CANONICAL RUNTIME : PRESERVED"
  echo "========================================"
else
  echo "========================================"
  echo "⚠ PATCH000.76 FAILED"
  echo
  echo "RESTORE IF REQUIRED:"
  echo "cp $BACKUP_DIR/WorkspaceRuntimeOwner.ts $OWNER"
  echo "========================================"
fi

echo
echo "MODIFIED:"
echo "  $OWNER"

echo
echo "NOT MODIFIED:"
echo "  WorkspaceRuntime"
echo "  WorkspaceRegistry"
echo "  WorkspaceService"
echo "  WorkspaceProvider"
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
echo "PATCH000.77 — WORKSPACE RUNTIME CONSTRUCTION LIFECYCLE VERIFICATION"

echo
echo "========================================"
echo " PATCH000.76 SELESAI"
echo "========================================"

exit 0
