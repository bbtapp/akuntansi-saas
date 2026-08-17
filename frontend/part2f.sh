#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 2F - ERP Component Generator"
echo "========================================="
echo ""

mkdir -p "$ROOT/generators"
mkdir -p "$ROOT/templates/erp-component"

########################################################
# erp-component.js
########################################################

cat > "$ROOT/generators/erp-component.js" <<'EOF'
import { createGenerator } from "./base-generator.js"

export const generateERPComponent =
    createGenerator("erp-component")
EOF

########################################################
# update generators index
########################################################

if ! grep -q 'erp-component.js' "$ROOT/generators/index.js"; then
cat >> "$ROOT/generators/index.js" <<'EOF'
export * from "./erp-component.js"
EOF
fi

########################################################
# Component Template
########################################################

cat > "$ROOT/templates/erp-component/{{NAME}}.tsx.tpl" <<'EOF'
import type { {{NAME}}Props } from "./{{NAME}}.types"

export function {{NAME}}({
    children,
    ...props
}: {{NAME}}Props){

    return (
        <div data-erp-component="{{NAME}}" {...props}>
            {children}
        </div>
    )

}
EOF

########################################################
# Types Template
########################################################

cat > "$ROOT/templates/erp-component/{{NAME}}.types.ts.tpl" <<'EOF'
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
# Constants Template
########################################################

cat > "$ROOT/templates/erp-component/{{NAME}}.constants.ts.tpl" <<'EOF'
export const {{NAME}}DisplayName="{{NAME}}"

export const {{NAME}}Category="erp"
EOF

########################################################
# Test Template
########################################################

cat > "$ROOT/templates/erp-component/{{NAME}}.test.tsx.tpl" <<'EOF'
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

cat > "$ROOT/templates/erp-component/index.ts.tpl" <<'EOF'
export * from "./{{NAME}}"
export * from "./{{NAME}}.types"
export * from "./{{NAME}}.constants"
EOF

echo ""
echo "✔ ERP Component Generator Installed"
echo ""