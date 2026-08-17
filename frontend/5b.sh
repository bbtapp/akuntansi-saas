#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 5B - Template Manifest Engine"
echo "==========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# manifest-engine.js
########################################################

cat > "$ROOT/core/manifest-engine.js" <<'EOF'
import fs from "node:fs"
import path from "node:path"

export function loadManifest(manifestPath){

    if(!fs.existsSync(manifestPath)){

        throw new Error(
            `Manifest not found: ${manifestPath}`
        )

    }

    return JSON.parse(
        fs.readFileSync(
            manifestPath,
            "utf8"
        )
    )

}

export function resolveTemplatePath(root,name){

    return path.join(
        root,
        "templates",
        name
    )

}
EOF

########################################################
# export
########################################################

if ! grep -q "manifest-engine" "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./manifest-engine.js"

EOF
fi

########################################################
# default manifest
########################################################

mkdir -p "$ROOT/templates/module"

cat > "$ROOT/templates/module/template.json" <<'EOF'
{
    "output":"src/modules/{{NAME}}",

    "files":[

        {

            "template":"module.ts.tpl",

            "output":"module.ts"

        },

        {

            "template":"navigation.ts.tpl",

            "output":"navigation.ts"

        },

        {

            "template":"permission.ts.tpl",

            "output":"permission.ts"

        },

        {

            "template":"workspace.ts.tpl",

            "output":"workspace.ts"

        },

        {

            "template":"route.ts.tpl",

            "output":"route.ts"

        },

        {

            "template":"index.ts.tpl",

            "output":"index.ts"

        }

    ]

}
EOF

echo ""
echo "✔ Template Manifest Engine Installed"
echo ""