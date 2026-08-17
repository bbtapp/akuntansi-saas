###############################################################################
# ERP SaaS Platform
# Sprint 2
# Part 2A
# Explorer Foundation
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
# Explorer Types
###############################################################################

section "Creating Explorer Types"

write_file "$ROOT/types/explorer.types.ts" <<'EOF'
export interface ExplorerNode {

    id: string

    title: string

    icon?: string

    children?: ExplorerNode[]

}
EOF

###############################################################################
# Explorer Data
###############################################################################

section "Creating Explorer Data"

write_file "$ROOT/services/explorer.data.ts" <<'EOF'
import type { ExplorerNode } from "../types/explorer.types"

export const explorerTree: ExplorerNode[] = [

    {

        id: "appearance",

        title: "Appearance"

    },

    {

        id: "layout",

        title: "Layout"

    },

    {

        id: "navigation",

        title: "Navigation"

    },

    {

        id: "workspace",

        title: "Workspace"

    },

    {

        id: "permission",

        title: "Permission"

    },

    {

        id: "modules",

        title: "Modules"

    }

]
EOF

###############################################################################
# Explorer Hooks
###############################################################################

section "Updating Hooks"

write_file "$ROOT/hooks/useExplorer.ts" <<'EOF'
import { explorerTree } from "../services/explorer.data"

export function useExplorer() {

    return explorerTree

}
EOF

###############################################################################
# Explorer Export
###############################################################################

section "Updating Export"

write_file "$ROOT/types/index.ts" <<'EOF'
export * from "./studio.types"
export * from "./explorer.types"
EOF

write_file "$ROOT/services/index.ts" <<'EOF'
export * from "./explorer.data"
EOF

write_file "$ROOT/hooks/index.ts" <<'EOF'
export * from "./useStudio"
export * from "./useExplorer"
EOF

###############################################################################
# Finish
###############################################################################

section "Sprint 2 Part 2A"

echo ""
echo "Explorer foundation created."
echo ""
echo "Next : Sprint 2 Part 2B"
###############################################################################
# Sprint 2
# Part 2B
# Explorer Tree
###############################################################################

section "Creating Explorer Tree"

###############################################################################
# ExplorerNode Component
###############################################################################

write_file "$ROOT/components/explorer/ExplorerNode.tsx" <<'EOF'
import { useStudio } from "../../hooks"
import type { ExplorerNode as Node } from "../../types"

interface Props {

    node: Node

}

export function ExplorerNode({

    node

}: Props) {

    const {

        state,

        setSelection

    } = useStudio()

    const active =
        state.selection === node.id

    return (

        <button
            type="button"
            onClick={() => setSelection(node.id as any)}
            className={[
                "flex w-full items-center rounded-md px-3 py-2 text-sm transition-colors",
                active
                    ? "bg-primary text-primary-foreground"
                    : "hover:bg-muted"
            ].join(" ")}
        >

            <span>

                {node.title}

            </span>

        </button>

    )

}
EOF

###############################################################################
# ExplorerTree Component
###############################################################################

write_file "$ROOT/components/explorer/ExplorerTree.tsx" <<'EOF'
import { explorerTree } from "../../services"

import { ExplorerNode } from "./ExplorerNode"

export function ExplorerTree() {

    return (

        <div className="space-y-1">

            {

                explorerTree.map(node => (

                    <ExplorerNode

                        key={node.id}

                        node={node}

                    />

                ))

            }

        </div>

    )

}
EOF

###############################################################################
# Explorer Component
###############################################################################

write_file "$ROOT/components/explorer/Explorer.tsx" <<'EOF'
import { ExplorerTree } from "./ExplorerTree"

export function Explorer() {

    return (

        <aside
            className="flex h-full flex-col border-r bg-background"
        >

            <div
                className="border-b px-4 py-3 font-semibold"
            >

                Explorer

            </div>

            <div
                className="flex-1 overflow-auto p-3"
            >

                <ExplorerTree />

            </div>

        </aside>

    )

}
EOF

###############################################################################
# Explorer Export
###############################################################################

write_file "$ROOT/components/explorer/index.ts" <<'EOF'
export * from "./Explorer"
export * from "./ExplorerTree"
export * from "./ExplorerNode"
export * from "./ExplorerItem"
EOF

###############################################################################
# Sprint Finish
###############################################################################

section "Sprint 2 Part 2B"

echo ""
echo "Explorer Tree created."
echo ""
echo "Continue : Sprint 2 Part 2C"
###############################################################################
# Sprint 2
# Part 2C
# Explorer Search + Group
###############################################################################

section "Creating Explorer Search"

###############################################################################
# Explorer Search
###############################################################################

write_file "$ROOT/components/explorer/ExplorerSearch.tsx" <<'EOF'
interface Props {

    value: string

    onChange(value: string): void

}

export function ExplorerSearch({

    value,

    onChange

}: Props) {

    return (

        <div className="border-b p-3">

            <input

                type="text"

                value={value}

                onChange={(event) =>

                    onChange(event.target.value)

                }

                placeholder="Search..."

                className="w-full rounded-md border bg-background px-3 py-2 text-sm outline-none"

            />

        </div>

    )

}
EOF

###############################################################################
# Explorer Group
###############################################################################

section "Creating Explorer Group"

write_file "$ROOT/components/explorer/ExplorerGroup.tsx" <<'EOF'
import type { ReactNode } from "react"

interface Props {

    title: string

    children: ReactNode

}

export function ExplorerGroup({

    title,

    children

}: Props) {

    return (

        <div className="space-y-2">

            <div
                className="px-3 text-xs font-semibold uppercase tracking-wide text-muted-foreground"
            >

                {title}

            </div>

            <div>

                {children}

            </div>

        </div>

    )

}
EOF

###############################################################################
# Explorer
###############################################################################

section "Updating Explorer"

write_file "$ROOT/components/explorer/Explorer.tsx" <<'EOF'
import { useMemo } from "react"
import { useState } from "react"

import { explorerTree } from "../../services"

import { ExplorerSearch } from "./ExplorerSearch"
import { ExplorerGroup } from "./ExplorerGroup"
import { ExplorerNode } from "./ExplorerNode"

export function Explorer() {

    const [

        keyword,

        setKeyword

    ] = useState("")

    const filtered = useMemo(() => {

        if (!keyword.trim()) {

            return explorerTree

        }

        return explorerTree.filter(node =>

            node.title
                .toLowerCase()
                .includes(

                    keyword.toLowerCase()

                )

        )

    }, [keyword])

    return (

        <aside
            className="flex h-full flex-col border-r bg-background"
        >

            <ExplorerSearch

                value={keyword}

                onChange={setKeyword}

            />

            <div
                className="flex-1 overflow-auto p-3"
            >

                <ExplorerGroup

                    title="Configuration"

                >

                    {

                        filtered.map(node => (

                            <ExplorerNode

                                key={node.id}

                                node={node}

                            />

                        ))

                    }

                </ExplorerGroup>

            </div>

        </aside>

    )

}
EOF

###############################################################################
# Explorer Export
###############################################################################

write_file "$ROOT/components/explorer/index.ts" <<'EOF'
export * from "./Explorer"
export * from "./ExplorerTree"
export * from "./ExplorerNode"
export * from "./ExplorerItem"
export * from "./ExplorerSearch"
export * from "./ExplorerGroup"
EOF

###############################################################################
# Sprint Finish
###############################################################################

section "Sprint 2 Part 2C"

echo ""
echo "Explorer Search completed."
echo ""
echo "Next : Sprint 2 Part 2D"
###############################################################################
# Sprint 2
# Part 2D
# Expand / Collapse Foundation
###############################################################################

section "Updating Explorer Types"

write_file "$ROOT/types/explorer.types.ts" <<'EOF'
export interface ExplorerNode {

    id: string

    title: string

    icon?: string

    expanded?: boolean

    children?: ExplorerNode[]

}
EOF

###############################################################################
# Explorer Item
###############################################################################

section "Creating Explorer Item"

write_file "$ROOT/components/explorer/ExplorerItem.tsx" <<'EOF'
import { useState } from "react"

import type { ExplorerNode as Node } from "../../types"

import { ExplorerNode } from "./ExplorerNode"

interface Props {

    node: Node

}

export function ExplorerItem({

    node

}: Props) {

    const [

        expanded,

        setExpanded

    ] = useState(

        node.expanded ?? true

    )

    const hasChildren =
        !!node.children?.length

    return (

        <div className="space-y-1">

            <div
                className="flex items-center gap-2"
            >

                {

                    hasChildren && (

                        <button

                            type="button"

                            onClick={() =>

                                setExpanded(

                                    value => !value

                                )

                            }

                            className="w-5 text-xs"

                        >

                            {

                                expanded
                                    ? "▼"
                                    : "▶"

                            }

                        </button>

                    )

                }

                <div className="flex-1">

                    <ExplorerNode

                        node={node}

                    />

                </div>

            </div>

            {

                expanded &&

                hasChildren && (

                    <div className="ml-6 space-y-1">

                        {

                            node.children!.map(

                                child => (

                                    <ExplorerItem

                                        key={child.id}

                                        node={child}

                                    />

                                )

                            )

                        }

                    </div>

                )

            }

        </div>

    )

}
EOF

###############################################################################
# Explorer Tree
###############################################################################

section "Updating Explorer Tree"

write_file "$ROOT/components/explorer/ExplorerTree.tsx" <<'EOF'
import type { ExplorerNode as Node } from "../../types"

import { ExplorerItem } from "./ExplorerItem"

interface Props {

    nodes: Node[]

}

export function ExplorerTree({

    nodes

}: Props) {

    return (

        <div className="space-y-1">

            {

                nodes.map(node => (

                    <ExplorerItem

                        key={node.id}

                        node={node}

                    />

                ))

            }

        </div>

    )

}
EOF

###############################################################################
# Explorer
###############################################################################

section "Updating Explorer"

write_file "$ROOT/components/explorer/Explorer.tsx" <<'EOF'
import { useMemo, useState } from "react"

import { explorerTree } from "../../services"

import { ExplorerGroup } from "./ExplorerGroup"
import { ExplorerSearch } from "./ExplorerSearch"
import { ExplorerTree } from "./ExplorerTree"

export function Explorer() {

    const [

        keyword,

        setKeyword

    ] = useState("")

    const filtered = useMemo(() => {

        if (!keyword.trim()) {

            return explorerTree

        }

        return explorerTree.filter(node =>

            node.title
                .toLowerCase()
                .includes(

                    keyword.toLowerCase()

                )

        )

    }, [keyword])

    return (

        <aside
            className="flex h-full flex-col border-r bg-background"
        >

            <ExplorerSearch

                value={keyword}

                onChange={setKeyword}

            />

            <div
                className="flex-1 overflow-auto p-3"
            >

                <ExplorerGroup

                    title="Configuration"

                >

                    <ExplorerTree

                        nodes={filtered}

                    />

                </ExplorerGroup>

            </div>

        </aside>

    )

}
EOF

###############################################################################
# Explorer Export
###############################################################################

section "Updating Explorer Export"

write_file "$ROOT/components/explorer/index.ts" <<'EOF'
export * from "./Explorer"
export * from "./ExplorerTree"
export * from "./ExplorerItem"
export * from "./ExplorerNode"
export * from "./ExplorerGroup"
export * from "./ExplorerSearch"
EOF

###############################################################################
# Sprint Finish
###############################################################################

section "Sprint 2 Part 2D"

echo ""
echo "Explorer recursive foundation created."
echo ""
echo "Continue : Sprint 2 Part 2E"
###############################################################################
# Sprint 2
# Part 2E
# Active Path + Expand State Foundation
###############################################################################

section "Updating Studio State"

write_file "$ROOT/state/StudioProvider.tsx" <<'EOF'
import { useMemo, useState } from "react"

import { StudioContext } from "./StudioContext"

interface Props {

    children: React.ReactNode

}

export function StudioProvider({

    children

}: Props) {

    const [

        selection,

        setSelection

    ] = useState<string | null>(null)

    const [

        dirty,

        setDirty

    ] = useState(false)

    const [

        preview,

        setPreview

    ] = useState(true)

    const [

        expanded,

        setExpanded

    ] = useState<string[]>([])

    function toggleExpanded(id: string) {

        setExpanded(current =>

            current.includes(id)

                ? current.filter(item => item !== id)

                : [...current, id]

        )

    }

    const value = useMemo(() => ({

        state: {

            selection,

            dirty,

            preview,

            expanded

        },

        setSelection(id: string) {

            setSelection(id)

            setDirty(true)

        },

        toggleExpanded,

        setPreview

    }), [

        selection,

        dirty,

        preview,

        expanded

    ])

    return (

        <StudioContext.Provider value={value}>

            {children}

        </StudioContext.Provider>

    )

}
EOF

###############################################################################
# Explorer Item
###############################################################################

section "Updating Explorer Item"

write_file "$ROOT/components/explorer/ExplorerItem.tsx" <<'EOF'
import { ExplorerNode } from "./ExplorerNode"

import { useStudio } from "../../hooks"

import type { ExplorerNode as Node } from "../../types"

interface Props {

    node: Node

}

export function ExplorerItem({

    node

}: Props) {

    const {

        state,

        toggleExpanded

    } = useStudio()

    const expanded =
        state.expanded.includes(node.id)

    const hasChildren =
        !!node.children?.length

    return (

        <div className="space-y-1">

            <div className="flex items-center gap-2">

                {

                    hasChildren && (

                        <button

                            type="button"

                            className="w-5 text-xs"

                            onClick={() =>

                                toggleExpanded(node.id)

                            }

                        >

                            {

                                expanded

                                    ? "▼"

                                    : "▶"

                            }

                        </button>

                    )

                }

                <div className="flex-1">

                    <ExplorerNode

                        node={node}

                    />

                </div>

            </div>

            {

                expanded &&

                hasChildren && (

                    <div className="ml-5 border-l pl-3 space-y-1">

                        {

                            node.children!.map(

                                child => (

                                    <ExplorerItem

                                        key={child.id}

                                        node={child}

                                    />

                                )

                            )

                        }

                    </div>

                )

            }

        </div>

    )

}
EOF

###############################################################################
# Explorer Node
###############################################################################

section "Updating Explorer Node"

write_file "$ROOT/components/explorer/ExplorerNode.tsx" <<'EOF'
import { useStudio } from "../../hooks"

import type { ExplorerNode as Node } from "../../types"

interface Props {

    node: Node

}

export function ExplorerNode({

    node

}: Props) {

    const {

        state,

        setSelection

    } = useStudio()

    const active =
        state.selection === node.id

    return (

        <button

            type="button"

            onClick={() =>

                setSelection(node.id)

            }

            className={[
                "w-full rounded-md px-3 py-2 text-left text-sm transition-colors",

                active

                    ? "bg-primary text-primary-foreground"

                    : "hover:bg-muted"

            ].join(" ")}

        >

            {node.title}

        </button>

    )

}
EOF

###############################################################################
# Finish
###############################################################################

section "Sprint 2 Part 2E"

echo ""
echo "Explorer active path foundation completed."
echo ""
echo "Next : Sprint 2 Final"