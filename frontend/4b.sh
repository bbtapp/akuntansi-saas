#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 4B - Workspace Engine Generator"
echo "==========================================="
echo ""

mkdir -p "$ROOT/templates/workspace"
mkdir -p "$ROOT/generators"

########################################################
# workspace-generator.js
########################################################

cat > "$ROOT/generators/workspace.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateWorkspace =
    createGenerator("workspace")
EOF

########################################################
# update generators index
########################################################

if ! grep -q 'workspace.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'

export * from "./workspace.js"

EOF
fi

########################################################
# update registry
########################################################

if ! grep -q '"workspace"' "$ROOT/config/registry.js"; then
cat >> "$ROOT/config/registry.js" <<'EOF'

registry.workspace = {

    template: "workspace",

    output: "src/workspaces"

}

EOF
fi

########################################################
# workspace manifest
########################################################

cat > "$ROOT/templates/workspace/workspace.json.tpl" <<'EOF'
{
    "id":"{{name}}",
    "name":"{{NAME}}",
    "description":"{{NAME}} Workspace",
    "enabled":true,
    "default":false
}
EOF

########################################################
# workspace.ts
########################################################

cat > "$ROOT/templates/workspace/workspace.ts.tpl" <<'EOF'
export const workspace = {

    id: "{{name}}",

    name: "{{NAME}}",

    modules: [],

    enabled: true

}
EOF

########################################################
# register.ts
########################################################

cat > "$ROOT/templates/workspace/register.ts.tpl" <<'EOF'
import { workspace } from "./workspace"

export function registerWorkspace(){

    return workspace

}
EOF

########################################################
# index.ts
########################################################

cat > "$ROOT/templates/workspace/index.ts.tpl" <<'EOF'
export * from "./workspace"
export * from "./register"
EOF

echo ""
echo "✔ Workspace Engine Generator Installed"
echo ""