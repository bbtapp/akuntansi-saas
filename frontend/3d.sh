#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 3D - Module Generator"
echo "========================================="
echo ""

mkdir -p "$ROOT/templates/module"
mkdir -p "$ROOT/generators"

########################################################
# module.js
########################################################

cat > "$ROOT/generators/module.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateModule =
    createGenerator("module")
EOF

########################################################
# update generators index
########################################################

if ! grep -q 'module.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'

export * from "./module.js"

EOF
fi

########################################################
# module.ts
########################################################

cat > "$ROOT/templates/module/{{NAME}}Module.ts.tpl" <<'EOF'
export const {{NAME}}Module={

    id:"{{name}}",

    name:"{{NAME}}",

    version:"1.0.0"

}
EOF

########################################################
# page
########################################################

cat > "$ROOT/templates/module/{{NAME}}Page.tsx.tpl" <<'EOF'
export function {{NAME}}Page(){

    return (

        <div>

            {{NAME}} Module

        </div>

    )

}
EOF

########################################################
# route
########################################################

cat > "$ROOT/templates/module/routes.ts.tpl" <<'EOF'
export const routes=[

]
EOF

########################################################
# service
########################################################

cat > "$ROOT/templates/module/{{NAME}}Service.ts.tpl" <<'EOF'
export class {{NAME}}Service{

}
EOF

########################################################
# store
########################################################

cat > "$ROOT/templates/module/{{NAME}}Store.ts.tpl" <<'EOF'
export class {{NAME}}Store{

}
EOF

########################################################
# index
########################################################

cat > "$ROOT/templates/module/index.ts.tpl" <<'EOF'
export * from "./{{NAME}}Module"
export * from "./{{NAME}}Page"
export * from "./{{NAME}}Service"
export * from "./{{NAME}}Store"
EOF

echo ""
echo "✔ Module Generator Installed"
echo ""