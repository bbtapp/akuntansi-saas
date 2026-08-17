#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 3C - Generator Dispatcher"
echo "========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# dispatcher.js
########################################################

cat > "$ROOT/core/dispatcher.js" <<'EOF'
import path from "node:path"

import { registry } from "../config/index.js"
import { generate } from "./generator-engine.js"

export function dispatch(type, name, options = {}) {

    const config = registry[type]

    if (!config) {
        throw new Error(
            `Unknown generator: ${type}`
        )
    }

    const destination = path.join(
        process.cwd(),
        config.output,
        name
    )

    return generate({
        type: config.template,
        name,
        destination,
        overwrite: options.overwrite ?? false
    })

}
EOF

########################################################
# update core exports
########################################################

if ! grep -q 'dispatcher.js' "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./dispatcher.js"
EOF
fi

########################################################
# replace cli.js
########################################################

cat > "$ROOT/cli.js" <<'EOF'
#!/usr/bin/env node

import { dispatch } from "./core/dispatcher.js"
import { registry } from "./config/index.js"

const [, , type, name] = process.argv

if (!type || !name) {

    console.error("")
    console.error("Usage:")
    console.error("  npm run make <type> <name>")
    console.error("")
    process.exit(1)

}

try {

    dispatch(type, name)

    console.log("")
    console.log(`✔ ${type} '${name}' created`)
    console.log("")

} catch (error) {

    console.error("")
    console.error(error.message)
    console.error("")
    console.error("Available generators:")

    Object.keys(registry).forEach(item => {
        console.error(`  - ${item}`)
    })

    console.error("")
    process.exit(1)

}
EOF

echo ""
echo "✔ Generator Dispatcher Installed"
echo ""