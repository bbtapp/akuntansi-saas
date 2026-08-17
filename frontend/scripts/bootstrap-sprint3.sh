###############################################################################
# Sprint 3
# Part 3A
# Inspector Foundation
###############################################################################

set -Eeuo pipefail

ROOT="src/studio"

###############################################################################
# Helpers
###############################################################################

section() {
    echo ""
    echo "============================================================"
    echo "$1"
    echo "============================================================"
}

write_file() {
    local FILE="$1"

    mkdir -p "$(dirname "$FILE")"

    cat > "$FILE"
}

###############################################################################
# Inspector Types
###############################################################################

section "Creating Inspector Types"

write_file "$ROOT/types/inspector.types.ts" <<'EOF'
export interface InspectorField {

    id: string

    label: string

    type: string

    value?: unknown

}

export interface InspectorSection {

    id: string

    title: string

    fields: InspectorField[]

}
EOF

###############################################################################
# Inspector Service
###############################################################################

section "Creating Inspector Data"

write_file "$ROOT/services/inspector.data.ts" <<'EOF'
import type { InspectorSection } from "../types"

export const inspectorSections: InspectorSection[] = [

    {

        id: "general",

        title: "General",

        fields: [

            {

                id: "name",

                label: "Name",

                type: "text"

            },

            {

                id: "description",

                label: "Description",

                type: "textarea"

            }

        ]

    },

    {

        id: "appearance",

        title: "Appearance",

        fields: [

            {

                id: "visible",

                label: "Visible",

                type: "switch"

            }

        ]

    }

]
EOF

###############################################################################
# Inspector Hook
###############################################################################

section "Creating Inspector Hook"

write_file "$ROOT/hooks/useInspector.ts" <<'EOF'
import { inspectorSections } from "../services"

export function useInspector() {

    return inspectorSections

}
EOF

###############################################################################
# Update Exports
###############################################################################

section "Updating Exports"

write_file "$ROOT/types/index.ts" <<'EOF'
export * from "./studio.types"
export * from "./explorer.types"
export * from "./inspector.types"
EOF

write_file "$ROOT/services/index.ts" <<'EOF'
export * from "./explorer.data"
export * from "./inspector.data"
EOF

write_file "$ROOT/hooks/index.ts" <<'EOF'
export * from "./useStudio"
export * from "./useExplorer"
export * from "./useInspector"
EOF

###############################################################################
# Inspector Components
###############################################################################

section "Creating Inspector Components"

write_file "$ROOT/components/inspector/InspectorField.tsx" <<'EOF'
import type { InspectorField as Field } from "../../types"

interface Props {

    field: Field

}

export function InspectorField({

    field

}: Props) {

    return (

        <div className="space-y-1">

            <label className="text-sm font-medium">

                {field.label}

            </label>

            <input

                className="w-full rounded-md border px-3 py-2"

                type="text"

            />

        </div>

    )

}
EOF

write_file "$ROOT/components/inspector/InspectorSection.tsx" <<'EOF'
import type { InspectorSection as Section } from "../../types"

import { InspectorField } from "./InspectorField"

interface Props {

    section: Section

}

export function InspectorSection({

    section

}: Props) {

    return (

        <div className="space-y-4">

            <h3 className="font-semibold">

                {section.title}

            </h3>

            {

                section.fields.map(field => (

                    <InspectorField

                        key={field.id}

                        field={field}

                    />

                ))

            }

        </div>

    )

}
EOF

write_file "$ROOT/components/inspector/Inspector.tsx" <<'EOF'
import { useInspector } from "../../hooks"

import { InspectorSection } from "./InspectorSection"

export function Inspector() {

    const sections = useInspector()

    return (

        <aside className="flex h-full flex-col border-l bg-background">

            <div className="border-b px-4 py-3 font-semibold">

                Inspector

            </div>

            <div className="flex-1 space-y-6 overflow-auto p-4">

                {

                    sections.map(section => (

                        <InspectorSection

                            key={section.id}

                            section={section}

                        />

                    ))

                }

            </div>

        </aside>

    )

}
EOF

write_file "$ROOT/components/inspector/index.ts" <<'EOF'
export * from "./Inspector"
export * from "./InspectorSection"
export * from "./InspectorField"
EOF

###############################################################################
# Finish
###############################################################################

section "Sprint 3 Part 3A"

echo ""
echo "Inspector Foundation created."
echo ""
echo "Continue : Sprint 3 Part 3B"