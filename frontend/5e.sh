#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 5E - ERP Kernel v1.0"
echo "==========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# kernel.js
########################################################

cat > "$ROOT/core/kernel.js" <<'EOF'
import { loadPlugins } from "./plugin-engine.js"
import { runHook } from "./hook-engine.js"
import { composeModule } from "./module-composer.js"
import { dispatch } from "./dispatcher.js"

export class Kernel {

    async boot(){

        this.plugins = loadPlugins()

    }

    async run(argv){

        await this.boot()

        const [, , type, name] = argv

        if(!type || !name){

            console.log("Usage:")
            console.log("npm run make module Inventory")
            return

        }

        await runHook("beforeCLI",{type,name})

        if(type==="module"){

            await composeModule(name)

        }else{

            await dispatch(type,name)

        }

        await runHook("afterCLI",{type,name})

    }

}

export const kernel = new Kernel()
EOF

########################################################
# update cli.js
########################################################

cat > "$ROOT/cli.js" <<'EOF'
#!/usr/bin/env node

import { kernel } from "./core/kernel.js"

await kernel.run(process.argv)
EOF

########################################################
# export
########################################################

if ! grep -q "kernel" "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./kernel.js"

EOF
fi

echo ""
echo "✔ ERP Kernel Installed"
echo ""