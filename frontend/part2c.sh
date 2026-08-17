#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 2C - Molecule Generator"
echo "========================================="
echo ""

mkdir -p "$ROOT/generators"
mkdir -p "$ROOT/templates/molecule"

########################################################
# molecule.js
########################################################

cat > "$ROOT/generators/molecule.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateMolecule =
    createGenerator("molecule")
EOF

########################################################
# update generators index
########################################################

cat > "$ROOT/generators/index.js" <<'EOF'
export * from "./base-generator.js"
export * from "./molecule.js"
EOF

########################################################
# Component template
########################################################

cat > "$ROOT/templates/molecule/{{NAME}}.tsx.tpl" <<'EOF'
import type {
    {{NAME}}Props
} from "./{{NAME}}.types"

export function {{NAME}}({

    children,

    ...props

}: {{NAME}}Props){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
EOF

########################################################
# Types template
########################################################

cat > "$ROOT/templates/molecule/{{NAME}}.types.ts.tpl" <<'EOF'
import type {
    HTMLAttributes,
    ReactNode
} from "react"

export interface {{NAME}}Props
extends HTMLAttributes<HTMLDivElement>{

    children?: ReactNode

}
EOF

########################################################
# Constants template
########################################################

cat > "$ROOT/templates/molecule/{{NAME}}.constants.ts.tpl" <<'EOF'
export const {{NAME}}DisplayName="{{NAME}}"
EOF

########################################################
# Test template
########################################################

cat > "$ROOT/templates/molecule/{{NAME}}.test.tsx.tpl" <<'EOF'
import { describe,it,expect } from "vitest"

describe("{{NAME}}",()=>{

    it("should work",()=>{

        expect(true).toBe(true)

    })

})
EOF

########################################################
# Index template
########################################################

cat > "$ROOT/templates/molecule/index.ts.tpl" <<'EOF'
export * from "./{{NAME}}"
export * from "./{{NAME}}.types"
EOF

echo ""
echo "✔ Molecule Generator Installed"
echo ""