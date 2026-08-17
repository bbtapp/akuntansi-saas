#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 4C - Navigation Engine Generator"
echo "==========================================="
echo ""

mkdir -p "$ROOT/templates/navigation"
mkdir -p "$ROOT/generators"

########################################################
# navigation-generator.js
########################################################

cat > "$ROOT/generators/navigation.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateNavigation =
    createGenerator("navigation")
EOF

########################################################
# update generators index
########################################################

if ! grep -q 'navigation.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'

export * from "./navigation.js"

EOF
fi

########################################################
# registry
########################################################

if ! grep -q '"navigation"' "$ROOT/config/registry.js"; then
cat >> "$ROOT/config/registry.js" <<'EOF'

registry.navigation = {

    template: "navigation",

    output: "src/navigation"

}

EOF
fi

########################################################
# navigation manifest
########################################################

cat > "$ROOT/templates/navigation/navigation.json.tpl" <<'EOF'
{
    "id":"{{name}}",
    "title":"{{NAME}}",
    "icon":"Package",
    "path":"/{{name}}",
    "order":100,
    "workspace":"default",
    "visible":true
}
EOF

########################################################
# navigation.ts
########################################################

cat > "$ROOT/templates/navigation/navigation.ts.tpl" <<'EOF'
export const navigation = {

    id: "{{name}}",

    title: "{{NAME}}",

    icon: "Package",

    path: "/{{name}}",

    order: 100,

    workspace: "default",

    visible: true

}
EOF

########################################################
# register.ts
########################################################

cat > "$ROOT/templates/navigation/register.ts.tpl" <<'EOF'
import { navigation } from "./navigation"

export function registerNavigation(){

    return navigation

}
EOF

########################################################
# index.ts
########################################################

cat > "$ROOT/templates/navigation/index.ts.tpl" <<'EOF'
export * from "./navigation"
export * from "./register"
EOF

echo ""
echo "✔ Navigation Engine Generator Installed"
echo ""