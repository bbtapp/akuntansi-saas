#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 5A - Auto Export Engine"
echo "==========================================="
echo ""

mkdir -p "$ROOT/core"

cat > "$ROOT/core/auto-export.js" <<'EOF'
import fs from "node:fs"
import path from "node:path"

export function autoExport(directory){

    const indexFile = path.join(directory,"index.ts")

    if(!fs.existsSync(directory)){
        return
    }

    const entries = fs.readdirSync(directory,{withFileTypes:true})

    const exports = []

    for(const entry of entries){

        if(!entry.isDirectory()){
            continue
        }

        exports.push(
            `export * from "./${entry.name}"`
        )

    }

    fs.writeFileSync(
        indexFile,
        exports.join("\n")+"\n"
    )

}
EOF

#######################################################
# export core
#######################################################

if ! grep -q "auto-export" "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./auto-export.js"

EOF
fi

echo ""
echo "✔ Auto Export Engine Installed"
echo ""