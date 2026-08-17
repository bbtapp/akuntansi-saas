#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 4D - Permission Engine Generator"
echo "==========================================="
echo ""

mkdir -p "$ROOT/templates/permission"
mkdir -p "$ROOT/generators"

########################################################
# permission.js
########################################################

cat > "$ROOT/generators/permission.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generatePermission =
    createGenerator("permission")
EOF

########################################################
# generators/index.js
########################################################

if ! grep -q 'permission.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'

export * from "./permission.js"

EOF
fi

########################################################
# registry
########################################################

if ! grep -q '"permission"' "$ROOT/config/registry.js"; then
cat >> "$ROOT/config/registry.js" <<'EOF'

registry.permission = {

    template:"permission",

    output:"src/permissions"

}

EOF
fi

########################################################
# permission.json
########################################################

cat > "$ROOT/templates/permission/permission.json.tpl" <<'EOF'
{
    "module":"{{name}}",
    "permissions":[
        "{{name}}.view",
        "{{name}}.create",
        "{{name}}.update",
        "{{name}}.delete",
        "{{name}}.export",
        "{{name}}.import",
        "{{name}}.approve"
    ]
}
EOF

########################################################
# permission.ts
########################################################

cat > "$ROOT/templates/permission/permission.ts.tpl" <<'EOF'
export const permissions = [

    "{{name}}.view",

    "{{name}}.create",

    "{{name}}.update",

    "{{name}}.delete",

    "{{name}}.export",

    "{{name}}.import",

    "{{name}}.approve"

]
EOF

########################################################
# roles.ts
########################################################

cat > "$ROOT/templates/permission/roles.ts.tpl" <<'EOF'
export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "{{name}}.view",
        "{{name}}.create",
        "{{name}}.update",
        "{{name}}.approve"

    ],

    staff: [

        "{{name}}.view",
        "{{name}}.create",
        "{{name}}.update"

    ],

    viewer: [

        "{{name}}.view"

    ]

}
EOF

########################################################
# register.ts
########################################################

cat > "$ROOT/templates/permission/register.ts.tpl" <<'EOF'
import { permissions } from "./permission"

export function registerPermissions(){

    return permissions

}
EOF

########################################################
# index.ts
########################################################

cat > "$ROOT/templates/permission/index.ts.tpl" <<'EOF'
export * from "./permission"
export * from "./roles"
export * from "./register"
EOF

echo ""
echo "✔ Permission Engine Generator Installed"
echo ""