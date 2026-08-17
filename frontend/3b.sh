#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 3B - CLI Command Parser"
echo "========================================="
echo ""

########################################################
# cli.js
########################################################

cat > "$ROOT/cli.js" <<'EOF'
#!/usr/bin/env node

import path from "node:path"

import { registry } from "./config/index.js"
import { generate } from "./core/generator-engine.js"

const [, , type, name] = process.argv

if (!type || !name) {
    console.error("")
    console.error("Usage:")
    console.error("  node scripts/cli.js <type> <name>")
    console.error("")
    process.exit(1)
}

const config = registry[type]

if (!config) {
    console.error("")
    console.error(`Unknown generator: ${type}`)
    console.error("")
    console.error("Available generators:")
    Object.keys(registry).forEach(item => {
        console.error(`  - ${item}`)
    })
    console.error("")
    process.exit(1)
}

const destination = path.join(
    process.cwd(),
    config.output,
    name
)

generate({
    type: config.template,
    name,
    destination
})

console.log("")
console.log(`✔ ${type} '${name}' created`)
console.log(`📁 ${destination}`)
console.log("")
EOF

########################################################
# package.json helper
########################################################

echo ""
echo "Tambahkan script berikut ke package.json:"
echo ""
echo '  "make": "node scripts/cli.js"'
echo ""
echo "✔ CLI Command Parser Installed"
echo ""