#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 3F - Route Generator"
echo "========================================="
echo ""

mkdir -p "$ROOT/generators"
mkdir -p "$ROOT/templates/route"

########################################################
# route.js
########################################################

cat > "$ROOT/generators/route.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateRoute =
    createGenerator("route")
EOF

########################################################
# update index
########################################################

if ! grep -q 'route.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'

export * from "./route.js"

EOF
fi

########################################################
# registry
########################################################

if ! grep -q 'route:' "$ROOT/config/registry.js"; then

sed -i '/crud:/a\
\
    route:{\
\
        template:"route",\
\
        output:"src/routes"\
\
    },' "$ROOT/config/registry.js"

fi

########################################################
# Route template
########################################################

cat > "$ROOT/templates/route/{{NAME}}.route.ts.tpl" <<'EOF'
import { createFileRoute } from "@tanstack/react-router"

export const Route =
    createFileRoute("/{{name}}")({

        component: {{NAME}}Page

    })

function {{NAME}}Page(){

    return (

        <div>

            {{NAME}} Page

        </div>

    )

}
EOF

########################################################
# index
########################################################

cat > "$ROOT/templates/route/index.ts.tpl" <<'EOF'
export * from "./{{NAME}}.route"
EOF

echo ""
echo "✔ Route Generator Installed"
echo ""