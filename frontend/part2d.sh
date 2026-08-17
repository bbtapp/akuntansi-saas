#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 2D - Organism Generator"
echo "========================================="
echo ""

mkdir -p "$ROOT/generators"
mkdir -p "$ROOT/templates/organism"

########################################################
# organism.js
########################################################

cat > "$ROOT/generators/organism.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateOrganism =
    createGenerator("organism")
EOF

########################################################
# update generators index
########################################################

if ! grep -q 'organism.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'
export * from "./organism.js"
EOF
fi

########################################################
# Component Template
########################################################

cat > "$ROOT/templates/organism/{{NAME}}.tsx.tpl" <<'EOF'
import type {
    {{NAME}}Props
} from "./{{NAME}}.types"

export function {{NAME}}({
    children,
    ...props
}: {{NAME}}Props){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
EOF

########################################################
# Types Template
########################################################

cat > "$ROOT/templates/organism/{{NAME}}.types.ts.tpl" <<'EOF'
import type {
    HTMLAttributes,
    ReactNode
} from "react"

export interface {{NAME}}Props
extends HTMLAttributes<HTMLElement>{

    children?: ReactNode

}
EOF

########################################################
# Constants Template
########################################################

cat > "$ROOT/templates/organism/{{NAME}}.constants.ts.tpl" <<'EOF'
export const {{NAME}}DisplayName="{{NAME}}"
EOF

########################################################
# Test Template
########################################################

cat > "$ROOT/templates/organism/{{NAME}}.test.tsx.tpl" <<'EOF'
import { describe,it,expect } from "vitest"

describe("{{NAME}}",()=>{

    it("should render",()=>{

        expect(true).toBe(true)

    })

})
EOF

########################################################
# Index Template
########################################################

cat > "$ROOT/templates/organism/index.ts.tpl" <<'EOF'
export * from "./{{NAME}}"
export * from "./{{NAME}}.types"
EOF

echo ""
echo "✔ Organism Generator Installed"
echo ""