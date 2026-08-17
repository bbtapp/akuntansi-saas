#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 4E - Module Composer"
echo "==========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# module-composer.js
########################################################

cat > "$ROOT/core/module-composer.js" <<'EOF'
import { dispatch } from "./dispatcher.js"

export async function composeModule(name){

    console.log("")
    console.log("Building ERP Module :",name)
    console.log("")

    const generators=[

        "module",

        "crud",

        "route",

        "workspace",

        "navigation",

        "permission"

    ]

    for(const generator of generators){

        console.log(
            "→",
            generator
        )

        await dispatch(
            generator,
            name
        )

    }

    console.log("")
    console.log(
        "ERP Module Created Successfully"
    )
    console.log("")

}
EOF

########################################################
# export
########################################################

if ! grep -q 'module-composer' "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./module-composer.js"

EOF
fi

########################################################
# update cli
########################################################

cat > "$ROOT/cli.js" <<'EOF'
#!/usr/bin/env node

import { composeModule } from "./core/module-composer.js"
import { dispatch } from "./core/dispatcher.js"

const [, , type, name] = process.argv

if(!type || !name){

    console.log("")
    console.log("Usage:")
    console.log("")
    console.log("npm run make module Inventory")
    console.log("npm run make crud Product")
    console.log("")
    process.exit(0)

}

if(type==="module"){

    await composeModule(name)

    process.exit(0)

}

await dispatch(type,name)
EOF

echo ""
echo "✔ Module Composer Installed"
echo ""