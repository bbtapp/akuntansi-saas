#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 5C - Plugin System"
echo "==========================================="
echo ""

mkdir -p "$ROOT/core"
mkdir -p "$ROOT/plugins"

########################################################
# plugin-engine.js
########################################################

cat > "$ROOT/core/plugin-engine.js" <<'EOF'
import fs from "node:fs"
import path from "node:path"

export function loadPlugins(root="scripts/plugins"){

    if(!fs.existsSync(root)){

        return []

    }

    const plugins=[]

    for(const folder of fs.readdirSync(root)){

        const manifest=path.join(
            root,
            folder,
            "plugin.json"
        )

        if(!fs.existsSync(manifest)){

            continue

        }

        plugins.push(

            JSON.parse(
                fs.readFileSync(
                    manifest,
                    "utf8"
                )
            )

        )

    }

    return plugins

}
EOF

########################################################
# export
########################################################

if ! grep -q "plugin-engine" "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./plugin-engine.js"

EOF
fi

########################################################
# sample plugin
########################################################

mkdir -p "$ROOT/plugins/sample"

cat > "$ROOT/plugins/sample/plugin.json" <<'EOF'
{
    "name":"sample",
    "version":"1.0.0",
    "description":"Sample ERP Plugin",
    "templates":[
        "module"
    ]
}
EOF

echo ""
echo "✔ Plugin System Installed"
echo ""