#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 5D - Hook Engine"
echo "==========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# hook-engine.js
########################################################

cat > "$ROOT/core/hook-engine.js" <<'EOF'
const hooks = new Map()

export function registerHook(event, callback){

    if(!hooks.has(event)){

        hooks.set(event, [])

    }

    hooks.get(event).push(callback)

}

export async function runHook(event, context){

    const callbacks = hooks.get(event) ?? []

    for(const callback of callbacks){

        await callback(context)

    }

}
EOF

########################################################
# export
########################################################

if ! grep -q "hook-engine" "$ROOT/core/index.js"; then
cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./hook-engine.js"

EOF
fi

echo ""
echo "✔ Hook Engine Installed"
echo ""