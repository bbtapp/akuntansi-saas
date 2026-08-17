#!/usr/bin/env bash

###############################################################################
# ERP Studio
# Bootstrap 01
# Foundation
#
# Part 1 / N
###############################################################################

set -Eeuo pipefail

ROOT="src/studio"

###############################################################################
# Helpers
###############################################################################

section() {
    echo ""
    echo "============================================================"
    echo "$1"
    echo "============================================================"
}

write_file() {
    local FILE="$1"

    mkdir -p "$(dirname "$FILE")"

    cat >"$FILE"
}

###############################################################################
# Directory Structure
###############################################################################

section "Creating Studio Directory Structure"

mkdir -p "$ROOT"

mkdir -p "$ROOT/app"

mkdir -p "$ROOT/components"

mkdir -p "$ROOT/components/common"

mkdir -p "$ROOT/components/explorer"

mkdir -p "$ROOT/components/inspector"

mkdir -p "$ROOT/components/preview"

mkdir -p "$ROOT/components/toolbar"

mkdir -p "$ROOT/hooks"

mkdir -p "$ROOT/providers"

mkdir -p "$ROOT/services"

mkdir -p "$ROOT/state"

mkdir -p "$ROOT/types"

mkdir -p "$ROOT/utils"

###############################################################################
# Root Export
###############################################################################

section "Creating Root Export"

write_file "$ROOT/index.ts" <<'EOF'
export * from "./app"

export * from "./components"

export * from "./hooks"

export * from "./providers"

export * from "./services"

export * from "./state"

export * from "./types"

export * from "./utils"
EOF

###############################################################################
# App Export
###############################################################################

section "Creating App Export"

write_file "$ROOT/app/index.ts" <<'EOF'
export * from "./StudioApp"

export * from "./StudioLayout"

export * from "./StudioShell"
EOF

###############################################################################
# Components Export
###############################################################################

section "Creating Components Export"

write_file "$ROOT/components/index.ts" <<'EOF'
export * from "./common"

export * from "./explorer"

export * from "./inspector"

export * from "./preview"

export * from "./toolbar"
EOF

###############################################################################
# Common Export
###############################################################################

write_file "$ROOT/components/common/index.ts" <<'EOF'
export * from "./Panel"

export * from "./Divider"

export * from "./ResizeHandle"

export * from "./ScrollArea"
EOF

###############################################################################
# Explorer Export
###############################################################################

write_file "$ROOT/components/explorer/index.ts" <<'EOF'
EOF

###############################################################################
# Inspector Export
###############################################################################

write_file "$ROOT/components/inspector/index.ts" <<'EOF'
EOF

###############################################################################
# Preview Export
###############################################################################

write_file "$ROOT/components/preview/index.ts" <<'EOF'
EOF

###############################################################################
# Toolbar Export
###############################################################################

write_file "$ROOT/components/toolbar/index.ts" <<'EOF'
EOF

###############################################################################
# Hook Export
###############################################################################

write_file "$ROOT/hooks/index.ts" <<'EOF'
EOF

###############################################################################
# Provider Export
###############################################################################

write_file "$ROOT/providers/index.ts" <<'EOF'
EOF

###############################################################################
# Service Export
###############################################################################

write_file "$ROOT/services/index.ts" <<'EOF'
EOF

###############################################################################
# State Export
###############################################################################

write_file "$ROOT/state/index.ts" <<'EOF'
EOF

###############################################################################
# Types Export
###############################################################################

write_file "$ROOT/types/index.ts" <<'EOF'
EOF

###############################################################################
# Utils Export
###############################################################################

write_file "$ROOT/utils/index.ts" <<'EOF'
EOF

###############################################################################
# Continue
###############################################################################

section "Bootstrap 01"

echo ""
echo "Foundation Part 1 completed."
echo ""
echo "Continue with bootstrap-01-foundation.sh (Part 2)"