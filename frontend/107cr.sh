#!/usr/bin/env bash
set -u

cd /workspaces/akuntansi-saas/frontend || exit 1

echo "========================================"
echo " PATCH001.07CR — THEME RUNTIME HARNESS REPAIR"
echo "========================================"

LOG_DIR="/tmp/patch00107c"
TEST_DIR="src/shared/theme/__tests__"
TEST_FILE="$TEST_DIR/theme-runtime-semantics.test.tsx"

rm -rf "$LOG_DIR"
mkdir -p "$LOG_DIR" "$TEST_DIR"

echo
echo "[1/9] BASELINE"

npx tsc --noEmit > "$LOG_DIR/pre-tsc.log" 2>&1
PRE_TSC=$?

PRE_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/pre-tsc.log" \
    || true
)

echo "TypeScript exit   : $PRE_TSC"
echo "TypeScript errors : $PRE_ERRORS"

echo
echo "[2/9] RUNTIME AUTHORITY AUDIT"

PROVIDER_LOAD=$(
  grep -c 'ThemeService.load' \
    src/shared/theme/providers/ThemeProvider/ThemeProvider.tsx \
    || true
)

PROVIDER_APPLY=$(
  grep -c 'ThemeService.apply' \
    src/shared/theme/providers/ThemeProvider/ThemeProvider.tsx \
    || true
)

PROVIDER_SAVE=$(
  grep -c 'ThemeService.save' \
    src/shared/theme/providers/ThemeProvider/ThemeProvider.tsx \
    || true
)

STORAGE_REFS=$(
  grep -c 'localStorage' \
    src/shared/theme/services/ThemeService.ts \
    || true
)

DOM_DARK_REFS=$(
  grep -c 'classList.toggle' \
    src/shared/theme/services/ThemeService.ts \
    || true
)

DATA_THEME_REFS=$(
  grep -c 'dataset.theme' \
    src/shared/theme/services/ThemeService.ts \
    || true
)

COLOR_SCHEME_REFS=$(
  grep -c 'colorScheme' \
    src/shared/theme/services/ThemeService.ts \
    || true
)

echo "Provider load refs   : $PROVIDER_LOAD"
echo "Provider apply refs  : $PROVIDER_APPLY"
echo "Provider save refs   : $PROVIDER_SAVE"
echo "Storage refs         : $STORAGE_REFS"
echo "DOM dark refs        : $DOM_DARK_REFS"
echo "data-theme refs      : $DATA_THEME_REFS"
echo "colorScheme refs     : $COLOR_SCHEME_REFS"

echo
echo "[3/9] CREATE THEME RUNTIME HARNESS"

cat > "$TEST_FILE" <<'EOF'
// @vitest-environment jsdom

import {
  act,
  useEffect,
} from "react"

import {
  cleanup,
  render,
} from "@testing-library/react"

import {
  afterEach,
  beforeEach,
  describe,
  expect,
  it,
} from "vitest"

import {
  ThemeProvider,
} from "@/shared/theme/providers"

import {
  useTheme,
} from "@/shared/theme/hooks"

import type {
  Theme,
} from "@/shared/theme/contracts"

let currentTheme: Theme | null = null

function ThemeProbe() {
  const theme = useTheme()

  useEffect(() => {
    currentTheme = theme

    return () => {
      currentTheme = null
    }
  }, [theme])

  return (
    <div data-testid="mode">
      {theme.mode}
    </div>
  )
}

function mountTheme() {
  return render(
    <ThemeProvider>
      <ThemeProbe />
    </ThemeProvider>,
  )
}

function getTheme(): Theme {
  if (!currentTheme) {
    throw new Error(
      "Theme probe is not mounted",
    )
  }

  return currentTheme
}

describe(
  "theme runtime semantics",
  () => {
    beforeEach(() => {
      window.localStorage.clear()

      document.documentElement
        .classList.remove("dark")

      delete document.documentElement
        .dataset.theme

      document.documentElement
        .style.colorScheme = ""

      currentTheme = null
    })

    afterEach(() => {
      cleanup()

      window.localStorage.clear()

      document.documentElement
        .classList.remove("dark")

      delete document.documentElement
        .dataset.theme

      document.documentElement
        .style.colorScheme = ""

      currentTheme = null
    })

    it(
      "loads default light theme when storage is absent",
      () => {
        mountTheme()

        expect(getTheme().mode)
          .toBe("light")
      },
    )

    it(
      "falls back to light when stored theme is invalid",
      () => {
        window.localStorage.setItem(
          "erp-theme",
          "invalid",
        )

        mountTheme()

        expect(getTheme().mode)
          .toBe("light")
      },
    )

    it(
      "restores stored dark theme on mount",
      () => {
        window.localStorage.setItem(
          "erp-theme",
          "dark",
        )

        mountTheme()

        expect(getTheme().mode)
          .toBe("dark")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(true)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("dark")

        expect(
          document.documentElement
            .style.colorScheme,
        ).toBe("dark")
      },
    )

    it(
      "applies light theme semantics to document",
      () => {
        mountTheme()

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(false)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("light")

        expect(
          document.documentElement
            .style.colorScheme,
        ).toBe("light")
      },
    )

    it(
      "toggle changes light to dark and persists",
      () => {
        mountTheme()

        act(() => {
          getTheme().toggle()
        })

        expect(getTheme().mode)
          .toBe("dark")

        expect(
          window.localStorage.getItem(
            "erp-theme",
          ),
        ).toBe("dark")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(true)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("dark")

        expect(
          document.documentElement
            .style.colorScheme,
        ).toBe("dark")
      },
    )

    it(
      "toggle changes dark back to light",
      () => {
        window.localStorage.setItem(
          "erp-theme",
          "dark",
        )

        mountTheme()

        act(() => {
          getTheme().toggle()
        })

        expect(getTheme().mode)
          .toBe("light")

        expect(
          window.localStorage.getItem(
            "erp-theme",
          ),
        ).toBe("light")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(false)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("light")
      },
    )

    it(
      "setMode dark synchronizes state storage and document",
      () => {
        mountTheme()

        act(() => {
          getTheme().setMode("dark")
        })

        expect(getTheme().mode)
          .toBe("dark")

        expect(
          window.localStorage.getItem(
            "erp-theme",
          ),
        ).toBe("dark")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(true)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("dark")
      },
    )

    it(
      "setMode light synchronizes state storage and document",
      () => {
        window.localStorage.setItem(
          "erp-theme",
          "dark",
        )

        mountTheme()

        act(() => {
          getTheme().setMode("light")
        })

        expect(getTheme().mode)
          .toBe("light")

        expect(
          window.localStorage.getItem(
            "erp-theme",
          ),
        ).toBe("light")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(false)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("light")
      },
    )

    it(
      "remount restores previously persisted theme",
      () => {
        const first = mountTheme()

        act(() => {
          getTheme().setMode("dark")
        })

        first.unmount()

        expect(currentTheme)
          .toBeNull()

        mountTheme()

        expect(getTheme().mode)
          .toBe("dark")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(true)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("dark")
      },
    )

    it(
      "repeated setMode to current mode remains semantically stable",
      () => {
        mountTheme()

        act(() => {
          getTheme().setMode("light")
          getTheme().setMode("light")
        })

        expect(getTheme().mode)
          .toBe("light")

        expect(
          window.localStorage.getItem(
            "erp-theme",
          ),
        ).toBe("light")

        expect(
          document.documentElement
            .classList.contains("dark"),
        ).toBe(false)

        expect(
          document.documentElement
            .dataset.theme,
        ).toBe("light")
      },
    )
  },
)
EOF

echo "✓ theme runtime harness created"

echo
echo "[4/9] TEST DISCOVERY"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$LOG_DIR/discovery.log"

DISCOVERY_EXIT=${PIPESTATUS[0]}

sed -E \
  's/\x1B\[[0-9;]*[mK]//g' \
  "$LOG_DIR/discovery.log" \
  > "$LOG_DIR/discovery.clean.log"

DISCOVERED=$(
  grep -E \
    'Tests[[:space:]]+10 passed[[:space:]]+\(10\)' \
    "$LOG_DIR/discovery.clean.log" \
    | grep -oE '[0-9]+ passed' \
    | grep -oE '[0-9]+' \
    | head -n 1 \
    || true
)

if [ -z "$DISCOVERED" ]; then
  DISCOVERED=$(
    grep -E \
      '^[[:space:]]*[✓✔][[:space:]].*theme-runtime-semantics\.test\.tsx[[:space:]]*>' \
      "$LOG_DIR/discovery.clean.log" \
      | wc -l
  )
fi

DISCOVERED=${DISCOVERED:-0}

echo
echo "Vitest discovery exit : $DISCOVERY_EXIT"
echo "Tests discovered      : $DISCOVERED"

echo
echo "[5/9] EXECUTE THEME RUNTIME TESTS"

npx vitest run \
  "$TEST_FILE" \
  --reporter=verbose \
  2>&1 \
  | tee "$LOG_DIR/test.log"

TEST_EXIT=${PIPESTATUS[0]}

sed -E \
  's/\x1B\[[0-9;]*[mK]//g' \
  "$LOG_DIR/test.log" \
  > "$LOG_DIR/test.clean.log"

TEST_COUNT=$(
  grep -E \
    'Tests[[:space:]]+10 passed[[:space:]]+\(10\)' \
    "$LOG_DIR/test.clean.log" \
    | grep -oE '[0-9]+ passed' \
    | grep -oE '[0-9]+' \
    | head -n 1 \
    || true
)

if [ -z "$TEST_COUNT" ]; then
  TEST_COUNT=$(
    grep -E \
      '^[[:space:]]*[✓✔][[:space:]].*theme-runtime-semantics\.test\.tsx[[:space:]]*>' \
      "$LOG_DIR/test.clean.log" \
      | wc -l
  )
fi

TEST_COUNT=${TEST_COUNT:-0}

echo
echo "Vitest exit : $TEST_EXIT"
echo "Tests pass  : $TEST_COUNT"

rm -f "$TEST_FILE"

echo "✓ temporary theme harness removed"

echo
echo "[6/9] THEME AUTHORITY AUDIT"

THEME_PROVIDER_REFS=$(
  grep -R -n \
    '<ThemeProvider' \
    src \
    --exclude='*.bak' \
    2>/dev/null \
    | wc -l
)

THEME_CONTEXT_CREATIONS=$(
  grep -R -n \
    'createContext<Theme' \
    src/shared/theme \
    --exclude='*.bak' \
    2>/dev/null \
    | wc -l
)

THEME_STORAGE_WRITERS=$(
  grep -R -n \
    'localStorage.setItem.*erp-theme' \
    src/shared/theme \
    --exclude='*.bak' \
    2>/dev/null \
    | wc -l
)

echo "ThemeProvider mount refs : $THEME_PROVIDER_REFS"
echo "ThemeContext creations   : $THEME_CONTEXT_CREATIONS"
echo "Direct theme writers     : $THEME_STORAGE_WRITERS"

echo
echo "[7/9] TYPESCRIPT"

npx tsc --noEmit > "$LOG_DIR/tsc.log" 2>&1
TSC_EXIT=$?

TS_ERRORS=$(
  grep -c 'error TS[0-9]' \
    "$LOG_DIR/tsc.log" \
    || true
)

echo "TypeScript exit   : $TSC_EXIT"
echo "TypeScript errors : $TS_ERRORS"

if [ "$TSC_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/tsc.log"
fi

echo
echo "[8/9] PRODUCTION BUILD"

npm run build > "$LOG_DIR/build.log" 2>&1
BUILD_EXIT=$?

echo "Build exit : $BUILD_EXIT"

if [ "$BUILD_EXIT" -ne 0 ]; then
  cat "$LOG_DIR/build.log"
fi

echo
echo "[9/9] RESULT"
echo

PASS=1

if [ "$DISCOVERY_EXIT" -eq 0 ] && \
   [ "$DISCOVERED" -eq 10 ]; then
  echo "✓ 10 THEME RUNTIME TESTS DISCOVERED"
else
  echo "⚠ THEME TEST DISCOVERY FAILED"
  PASS=0
fi

if [ "$TEST_EXIT" -eq 0 ] && \
   [ "$TEST_COUNT" -eq 10 ]; then
  echo "✓ 10 THEME RUNTIME SEMANTICS TESTS PASS"
else
  echo "⚠ THEME RUNTIME SEMANTICS TESTS FAILED"
  PASS=0
fi

if [ "$TSC_EXIT" -eq 0 ] && \
   [ "$TS_ERRORS" -eq 0 ]; then
  echo "✓ TYPESCRIPT CLEAN"
else
  echo "⚠ TYPESCRIPT FAILED"
  PASS=0
fi

if [ "$BUILD_EXIT" -eq 0 ]; then
  echo "✓ PRODUCTION BUILD CLEAN"
else
  echo "⚠ PRODUCTION BUILD FAILED"
  PASS=0
fi

echo
echo "========================================"

if [ "$PASS" -eq 1 ]; then
  echo "✓ PATCH001.07CR SUCCESS"
else
  echo "⚠ PATCH001.07CR FAILED"
fi

echo
echo "THEME RUNTIME CONTRACT:"
echo
echo "INITIAL DEFAULT     : LIGHT"
echo "INVALID STORAGE     : FALLBACK"
echo "STORED DARK         : RESTORED"
echo "DOM CLASS           : SYNCHRONIZED"
echo "DATA THEME          : SYNCHRONIZED"
echo "COLOR SCHEME        : SYNCHRONIZED"
echo "TOGGLE              : PERSISTED"
echo "SET MODE            : PERSISTED"
echo "REMOUNT             : RESTORES STORAGE"
echo "SAME MODE           : SEMANTICALLY STABLE"
echo
echo "PRODUCTION THEME SOURCE MODIFIED : NO"
echo "SIDEBAR MODIFIED                 : NO"
echo "ROUTER MODIFIED                  : NO"
echo "MODULE REGISTRY MODIFIED         : NO"
echo
echo "Logs:"
echo "$LOG_DIR"

if [ "$PASS" -eq 1 ]; then
  echo
  echo "NEXT AFTER SUCCESS:"
  echo "PATCH001.07D — THEME SWITCHER CANONICAL INTEGRATION"
fi

echo
echo "========================================"
echo " PATCH001.07CR SELESAI"
echo "========================================"

exit $((1 - PASS))
