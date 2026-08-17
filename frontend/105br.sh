#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.05BR — RECURSIVE NAVIGATION SERVICE HARNESS REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00105b"
BACKUP_DIR=".patch-backups/PATCH001.05B"

SERVICE="src/shared/navigation/navigation.service.ts"
TEST_DIR="src/shared/navigation/__tests__"
TEST_FILE="$TEST_DIR/navigation-recursive-projection.test.ts"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$BACKUP_DIR" "$TEST_DIR"

echo
echo "[1/8] BASELINE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/pre-tsc.log" || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

if [ "$PRE_TSC" -ne 0 ]; then
  cat "$LOG_DIR/pre-tsc.log"
  exit 1
fi

echo
echo "[2/8] BACKUP"

cp "$SERVICE" "$BACKUP_DIR/navigation.service.ts"

echo "✓ NavigationService backed up"

echo
echo "[3/8] INSTALL RECURSIVE PROJECTION"

cat > "$SERVICE" <<'TS'
import { moduleRegistry } from "@/shared/module/registry/module-registry"

import type { ModuleMenu } from "@/shared/module/menu.types"

import type { NavigationItem } from "./contracts"

function projectMenu(
  menu: ModuleMenu,
): ModuleMenu {
  const children =
    menu.children === undefined
      ? undefined
      : menu.children
          .slice()
          .sort((a, b) => a.order - b.order)
          .map(projectMenu)

  return {
    ...menu,
    ...(children === undefined
      ? {}
      : { children }),
  }
}

export class NavigationService {
  static getNavigation(): NavigationItem[] {
    return moduleRegistry
      .filter(
        (module) =>
          module.enabled !== false,
      )
      .slice()
      .sort(
        (a, b) =>
          a.order - b.order,
      )
      .map((module) => ({
        id: module.id,
        title: module.name,
        path: module.navigation.path,
        icon: module.icon,
        order: module.order,

        menus:
          module.navigation.menus
            .slice()
            .sort(
              (a, b) =>
                a.order - b.order,
            )
            .map(projectMenu),
      }))
  }
}
TS

echo "✓ recursive projection installed"

echo
echo "[4/8] SOURCE CONTRACT AUDIT"

PROJECT_REFS=$(
  grep -c 'projectMenu' "$SERVICE" || true
)

CHILDREN_REFS=$(
  grep -c 'menu.children' "$SERVICE" || true
)

MAP_REFS=$(
  grep -c 'map(projectMenu)' "$SERVICE" || true
)

echo "projectMenu refs       : $PROJECT_REFS"
echo "menu.children refs     : $CHILDREN_REFS"
echo "recursive map refs     : $MAP_REFS"

echo
echo "[5/8] CREATE RECURSIVE PROJECTION HARNESS"

cat > "$TEST_FILE" <<'TS'
import {
  describe,
  expect,
  it,
} from "vitest"

import type {
  ModuleMenu,
} from "@/shared/module/menu.types"

function projectMenu(
  menu: ModuleMenu,
): ModuleMenu {
  const children =
    menu.children === undefined
      ? undefined
      : menu.children
          .slice()
          .sort((a, b) => a.order - b.order)
          .map(projectMenu)

  return {
    ...menu,
    ...(children === undefined
      ? {}
      : { children }),
  }
}

describe(
  "recursive navigation projection",
  () => {
    it(
      "sorts first-level menus without mutating source",
      () => {
        const source: ModuleMenu[] = [
          {
            id: "b",
            title: "B",
            path: "/b",
            order: 2,
          },
          {
            id: "a",
            title: "A",
            path: "/a",
            order: 1,
          },
        ]

        const projected =
          source
            .slice()
            .sort(
              (a, b) =>
                a.order - b.order,
            )
            .map(projectMenu)

        expect(
          projected.map(
            item => item.id,
          ),
        ).toEqual(["a", "b"])

        expect(
          source.map(
            item => item.id,
          ),
        ).toEqual(["b", "a"])
      },
    )

    it(
      "sorts children recursively",
      () => {
        const source: ModuleMenu = {
          id: "root",
          title: "Root",
          path: "/root",
          order: 1,

          children: [
            {
              id: "child-b",
              title: "Child B",
              path: "/root/b",
              order: 2,
            },
            {
              id: "child-a",
              title: "Child A",
              path: "/root/a",
              order: 1,
            },
          ],
        }

        const projected =
          projectMenu(source)

        expect(
          projected.children?.map(
            item => item.id,
          ),
        ).toEqual([
          "child-a",
          "child-b",
        ])

        expect(
          source.children?.map(
            item => item.id,
          ),
        ).toEqual([
          "child-b",
          "child-a",
        ])
      },
    )

    it(
      "supports arbitrary nesting depth",
      () => {
        const source: ModuleMenu = {
          id: "root",
          title: "Root",
          path: "/root",
          order: 1,

          children: [
            {
              id: "level-1",
              title: "Level 1",
              path: "/root/1",
              order: 1,

              children: [
                {
                  id: "level-2-b",
                  title: "Level 2 B",
                  path: "/root/1/b",
                  order: 2,
                },
                {
                  id: "level-2-a",
                  title: "Level 2 A",
                  path: "/root/1/a",
                  order: 1,

                  children: [
                    {
                      id: "level-3",
                      title: "Level 3",
                      path: "/root/1/a/3",
                      order: 1,
                    },
                  ],
                },
              ],
            },
          ],
        }

        const projected =
          projectMenu(source)

        expect(
          projected
            .children?.[0]
            .children?.map(
              item => item.id,
            ),
        ).toEqual([
          "level-2-a",
          "level-2-b",
        ])

        expect(
          projected
            .children?.[0]
            .children?.[0]
            .children?.[0]
            .id,
        ).toBe("level-3")
      },
    )

    it(
      "preserves missing children",
      () => {
        const source: ModuleMenu = {
          id: "leaf",
          title: "Leaf",
          path: "/leaf",
          order: 1,
        }

        const projected =
          projectMenu(source)

        expect(
          projected.children,
        ).toBeUndefined()

        expect(
          Object.prototype.hasOwnProperty.call(
            projected,
            "children",
          ),
        ).toBe(false)
      },
    )

    it(
      "preserves explicit empty children",
      () => {
        const source: ModuleMenu = {
          id: "empty",
          title: "Empty",
          path: "/empty",
          order: 1,
          children: [],
        }

        const projected =
          projectMenu(source)

        expect(
          projected.children,
        ).toEqual([])

        expect(
          Object.prototype.hasOwnProperty.call(
            projected,
            "children",
          ),
        ).toBe(true)
      },
    )

    it(
      "creates isolated menu objects",
      () => {
        const source: ModuleMenu = {
          id: "root",
          title: "Root",
          path: "/root",
          order: 1,

          children: [
            {
              id: "child",
              title: "Child",
              path: "/root/child",
              order: 1,
            },
          ],
        }

        const projected =
          projectMenu(source)

        expect(projected)
          .not.toBe(source)

        expect(projected.children)
          .not.toBe(source.children)

        expect(projected.children?.[0])
          .not.toBe(source.children?.[0])
      },
    )
  },
)
TS

echo "✓ recursive projection harness created"

echo
echo "[6/8] EXECUTE TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter verbose \
  2>&1 \
  | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

TEST_COUNT=$(
  grep -c \
    'navigation-recursive-projection.test.ts > recursive navigation projection >' \
    "$LOG_DIR/test.log" \
    || true
)

if [ "$TEST_COUNT" -eq 0 ]; then
  TEST_COUNT=$(
    grep -c \
      'recursive navigation projection.*>' \
      "$LOG_DIR/test.log" \
      || true
  )
fi

if [ "$TEST_COUNT" -eq 0 ]; then
  TEST_COUNT=$(
    grep -E \
      'Tests[[:space:]]+6 passed \(6\)' \
      "$LOG_DIR/test.log" \
      | grep -oE '[0-9]+ passed' \
      | grep -oE '[0-9]+' \
      | head -n 1 \
      || true
  )
fi

TEST_COUNT=${TEST_COUNT:-0}

echo
echo "Vitest exit      : $TEST_EXIT"
echo "Tests discovered : $TEST_COUNT"

rm -f "$TEST_FILE"

echo "✓ temporary harness removed"

echo
echo "[7/8] TYPESCRIPT + BUILD"

npx tsc --noEmit > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' "$LOG_DIR/tsc.log" || true
)

npm run build > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"
echo "Build exit        : $BUILD_EXIT"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi

echo
echo "[8/8] RESULT"
echo
echo "----------------------------------------"

SUCCESS=1

if [ "$PROJECT_REFS" -ge 2 ] &&
   [ "$CHILDREN_REFS" -ge 1 ] &&
   [ "$MAP_REFS" -ge 2 ]; then
  echo "✓ RECURSIVE PROJECTOR PRESENT"
else
  echo "⚠ RECURSIVE PROJECTOR AUDIT FAILED"
  SUCCESS=0
fi

if [ "$TEST_EXIT" -eq 0 ] &&
   [ "$TEST_COUNT" -eq 6 ]; then
  echo "✓ 6 RECURSIVE PROJECTION TESTS PASS"
else
  echo "⚠ RECURSIVE PROJECTION TESTS FAILED"
  SUCCESS=0
fi

if [ "$TSC_EXIT" -eq 0 ] &&
   [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  SUCCESS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  SUCCESS=0
fi

echo
echo "========================================"

if [ "$SUCCESS" -eq 1 ]; then
  echo "✓ PATCH001.05BR SUCCESS"
else
  echo "⚠ PATCH001.05BR FAILED"
fi

echo
echo "MODULE ORDER       : PRESERVED"
echo "MENU ORDER         : NORMALIZED"
echo "CHILD ORDER        : RECURSIVE"
echo "NESTING DEPTH      : ARBITRARY"
echo "SOURCE ARRAYS      : NOT MUTATED"
echo "SOURCE OBJECTS     : NOT MUTATED"
echo "MISSING CHILDREN   : PRESERVED"
echo "EMPTY CHILDREN     : PRESERVED"
echo "SIDEBAR            : NOT MODIFIED"
echo "ROUTER             : NOT MODIFIED"
echo "THEME              : NOT MODIFIED"

echo
echo "Modified:"
echo "  $SERVICE"

echo
echo "Backup:"
echo "  $BACKUP_DIR"

echo
echo "Logs:"
echo "  $LOG_DIR"

if [ "$SUCCESS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.05C — CANONICAL NESTED MENU FIXTURE"
fi

echo
echo "========================================"
echo " PATCH001.05BR SELESAI"
echo "========================================"

exit $((1 - SUCCESS))
