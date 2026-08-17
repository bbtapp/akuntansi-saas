#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 3E - CRUD Generator"
echo "========================================="
echo ""

mkdir -p "$ROOT/generators"
mkdir -p "$ROOT/templates/crud"

########################################################
# CRUD Generator
########################################################

cat > "$ROOT/generators/crud.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateCrud =
    createGenerator("crud")
EOF

########################################################
# Update index
########################################################

if ! grep -q 'crud.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'

export * from "./crud.js"

EOF
fi

########################################################
# api
########################################################

mkdir -p "$ROOT/templates/crud/api"

cat > "$ROOT/templates/crud/api/{{name}}.api.ts.tpl" <<'EOF'
export class {{NAME}}Api {

}
EOF

cat > "$ROOT/templates/crud/api/index.ts.tpl" <<'EOF'
export * from "./{{name}}.api"
EOF

########################################################
# services
########################################################

mkdir -p "$ROOT/templates/crud/services"

cat > "$ROOT/templates/crud/services/{{name}}.service.ts.tpl" <<'EOF'
export class {{NAME}}Service {

}
EOF

cat > "$ROOT/templates/crud/services/index.ts.tpl" <<'EOF'
export * from "./{{name}}.service"
EOF

########################################################
# model
########################################################

mkdir -p "$ROOT/templates/crud/model"

cat > "$ROOT/templates/crud/model/{{name}}.store.ts.tpl" <<'EOF'
export class {{NAME}}Store {

}
EOF

cat > "$ROOT/templates/crud/model/{{name}}.types.ts.tpl" <<'EOF'
export interface {{NAME}} {

}
EOF

cat > "$ROOT/templates/crud/model/index.ts.tpl" <<'EOF'
export * from "./{{name}}.store"
export * from "./{{name}}.types"
EOF

########################################################
# hooks
########################################################

mkdir -p "$ROOT/templates/crud/hooks"

cat > "$ROOT/templates/crud/hooks/use{{NAME}}.ts.tpl" <<'EOF'
export function use{{NAME}}(){

}
EOF

cat > "$ROOT/templates/crud/hooks/index.ts.tpl" <<'EOF'
export * from "./use{{NAME}}"
EOF

########################################################
# ui
########################################################

mkdir -p "$ROOT/templates/crud/ui"

cat > "$ROOT/templates/crud/ui/{{NAME}}Form.tsx.tpl" <<'EOF'
export function {{NAME}}Form(){

    return null

}
EOF

cat > "$ROOT/templates/crud/ui/{{NAME}}Table.tsx.tpl" <<'EOF'
export function {{NAME}}Table(){

    return null

}
EOF

cat > "$ROOT/templates/crud/ui/index.ts.tpl" <<'EOF'
export * from "./{{NAME}}Form"
export * from "./{{NAME}}Table"
EOF

########################################################
# root index
########################################################

cat > "$ROOT/templates/crud/index.ts.tpl" <<'EOF'
export * from "./api"
export * from "./services"
export * from "./model"
export * from "./hooks"
export * from "./ui"
EOF

echo ""
echo "✔ CRUD Generator Installed"
echo ""