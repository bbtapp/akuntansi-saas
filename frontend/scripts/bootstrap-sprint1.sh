#!/usr/bin/env bash

###############################################################################
# ERP SaaS Platform
# Sprint  : 1 Final
# Part    : 1A
# Purpose : Studio Foundation Bootstrap
###############################################################################

set -Eeuo pipefail

###############################################################################
# Variables
###############################################################################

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
# Header
###############################################################################

clear

echo ""
echo "############################################################"
echo "#"
echo "# ERP SaaS Platform"
echo "# Sprint 1 Final"
echo "# Part 1A"
echo "#"
echo "############################################################"

###############################################################################
# Studio Folder
###############################################################################

section "Creating Studio Folder Structure"

mkdir -p "$ROOT"

mkdir -p "$ROOT/app"

mkdir -p "$ROOT/components"
mkdir -p "$ROOT/components/explorer"
mkdir -p "$ROOT/components/inspector"
mkdir -p "$ROOT/components/preview"
mkdir -p "$ROOT/components/toolbar"

mkdir -p "$ROOT/hooks"

mkdir -p "$ROOT/panels"

mkdir -p "$ROOT/providers"

mkdir -p "$ROOT/services"

mkdir -p "$ROOT/state"

mkdir -p "$ROOT/types"

mkdir -p "$ROOT/utils"

###############################################################################
# Summary
###############################################################################

section "Studio Structure"

find "$ROOT" -maxdepth 2 -type d | sort

echo ""
echo "Sprint 1 Final - Part 1A completed."
echo ""
echo "Continue with Part 1B."
###############################################################################
# Barrel Export
###############################################################################

section "Creating Studio Barrel Export"

write_file "$ROOT/app/index.ts" <<'EOF'
export * from "./StudioApp"
export * from "./StudioLayout"
EOF

write_file "$ROOT/components/index.ts" <<'EOF'
export * from "./explorer"
export * from "./inspector"
export * from "./preview"
export * from "./toolbar"
EOF

write_file "$ROOT/components/explorer/index.ts" <<'EOF'
export * from "./Explorer"
export * from "./ExplorerItem"
EOF

write_file "$ROOT/components/inspector/index.ts" <<'EOF'
export * from "./Inspector"
export * from "./PropertyEditor"
EOF

write_file "$ROOT/components/preview/index.ts" <<'EOF'
export * from "./Preview"
EOF

write_file "$ROOT/components/toolbar/index.ts" <<'EOF'
export * from "./StudioToolbar"
EOF

write_file "$ROOT/hooks/index.ts" <<'EOF'
export * from "./useStudio"
EOF

write_file "$ROOT/providers/index.ts" <<'EOF'
export * from "../state"
EOF

write_file "$ROOT/services/index.ts" <<'EOF'
export {}
EOF

write_file "$ROOT/state/index.ts" <<'EOF'
export * from "./StudioContext"
export * from "./StudioProvider"
EOF

write_file "$ROOT/types/index.ts" <<'EOF'
export * from "./studio.types"
EOF

write_file "$ROOT/utils/index.ts" <<'EOF'
export {}
EOF

write_file "$ROOT/index.ts" <<'EOF'
export * from "./app"
export * from "./components"
export * from "./hooks"
export * from "./providers"
export * from "./services"
export * from "./state"
export * from "./types"
export * from "./utils"
EOF

###############################################################################
# Verify Structure
###############################################################################

section "Verifying Studio Structure"

find "$ROOT" -maxdepth 2 | sort

echo ""
echo "✓ Barrel export created."

echo ""
echo "Sprint 1 Final - Part 1B completed."
echo ""
echo "Continue with Part 1C."
###############################################################################
# Studio Types
###############################################################################

section "Creating Studio Types"

write_file "$ROOT/types/studio.types.ts" <<'EOF'
export type StudioSelection =
    | "appearance"
    | "layout"
    | "navigation"
    | "workspace"
    | "permission"
    | "module"
    | "dashboard"

export interface StudioState {

    selection: StudioSelection

    dirty: boolean

    preview: boolean

}

export interface StudioContextValue {

    state: StudioState

    setSelection(
        selection: StudioSelection
    ): void

}
EOF

###############################################################################
# Studio Context
###############################################################################

section "Creating Studio Context"

write_file "$ROOT/state/StudioContext.tsx" <<'EOF'
import { createContext } from "react"

import type {
    StudioContextValue
} from "../types"

export const StudioContext =
    createContext<StudioContextValue | null>(
        null
    )
EOF

###############################################################################
# Studio Provider
###############################################################################

section "Creating Studio Provider"

write_file "$ROOT/state/StudioProvider.tsx" <<'EOF'
import { useMemo } from "react"
import { useState } from "react"

import type { ReactNode } from "react"

import { StudioContext } from "./StudioContext"

import type {
    StudioSelection,
    StudioState
} from "../types"

interface Props {

    children: ReactNode

}

export function StudioProvider({

    children

}: Props) {

    const [state, setState] =
        useState<StudioState>({

            selection: "navigation",

            dirty: false,

            preview: true

        })

    const value = useMemo(() => ({

        state,

        setSelection(
            selection: StudioSelection
        ) {

            setState(previous => ({

                ...previous,

                selection

            }))

        }

    }), [state])

    return (

        <StudioContext.Provider
            value={value}
        >

            {children}

        </StudioContext.Provider>

    )

}
EOF

###############################################################################
# useStudio
###############################################################################

section "Creating Studio Hook"

write_file "$ROOT/hooks/useStudio.ts" <<'EOF'
import { useContext } from "react"

import { StudioContext } from "../state"

export function useStudio() {

    const context =
        useContext(StudioContext)

    if (!context) {

        throw new Error(

            "useStudio must be used inside StudioProvider"

        )

    }

    return context

}
EOF

###############################################################################
# Completed
###############################################################################

section "Sprint 1 Final Part 1C"

echo ""
echo "Foundation completed."
echo ""
echo "Next : Part 1D"
###############################################################################
# Studio Application
###############################################################################

section "Creating Studio Application"

write_file "$ROOT/app/StudioApp.tsx" <<'EOF'
import { StudioProvider } from "../state"
import { StudioLayout } from "./StudioLayout"

export function StudioApp() {
    return (
        <StudioProvider>
            <StudioLayout />
        </StudioProvider>
    )
}
EOF

###############################################################################
# Studio Layout
###############################################################################

write_file "$ROOT/app/StudioLayout.tsx" <<'EOF'
import { Explorer } from "../components/explorer"
import { Inspector } from "../components/inspector"
import { Preview } from "../components/preview"
import { StudioToolbar } from "../components/toolbar"

export function StudioLayout() {
    return (
        <div className="flex h-screen flex-col bg-background">

            <StudioToolbar />

            <div className="grid flex-1 grid-cols-[280px_1fr_340px] overflow-hidden">

                <Explorer />

                <Preview />

                <Inspector />

            </div>

        </div>
    )
}
EOF

###############################################################################
# Explorer
###############################################################################

section "Creating Explorer"

write_file "$ROOT/components/explorer/Explorer.tsx" <<'EOF'
import { ExplorerItem } from "./ExplorerItem"

export function Explorer() {
    return (
        <aside className="border-r bg-background">

            <div className="border-b px-4 py-3 font-semibold">
                Explorer
            </div>

            <div className="p-2">

                <ExplorerItem title="Appearance" />

                <ExplorerItem title="Layout" />

                <ExplorerItem title="Navigation" />

                <ExplorerItem title="Workspace" />

                <ExplorerItem title="Permission" />

                <ExplorerItem title="Modules" />

            </div>

        </aside>
    )
}
EOF

write_file "$ROOT/components/explorer/ExplorerItem.tsx" <<'EOF'
interface Props {
    title: string
}

export function ExplorerItem({
    title
}: Props) {
    return (
        <button
            className="flex w-full rounded-md px-3 py-2 text-left text-sm transition hover:bg-muted"
        >
            {title}
        </button>
    )
}
EOF

###############################################################################
# Preview
###############################################################################

section "Creating Preview"

write_file "$ROOT/components/preview/Preview.tsx" <<'EOF'
export function Preview() {
    return (
        <main className="flex items-center justify-center bg-muted/30">

            <div className="rounded-lg border bg-background p-8 shadow-sm">

                Preview Area

            </div>

        </main>
    )
}
EOF

###############################################################################
# Inspector
###############################################################################

section "Creating Inspector"

write_file "$ROOT/components/inspector/Inspector.tsx" <<'EOF'
import { PropertyEditor } from "./PropertyEditor"

export function Inspector() {
    return (
        <aside className="border-l bg-background">

            <div className="border-b px-4 py-3 font-semibold">
                Inspector
            </div>

            <PropertyEditor />

        </aside>
    )
}
EOF

write_file "$ROOT/components/inspector/PropertyEditor.tsx" <<'EOF'
export function PropertyEditor() {
    return (
        <div className="space-y-4 p-4">

            <p className="text-sm text-muted-foreground">
                Select an item from Explorer to edit its properties.
            </p>

        </div>
    )
}
EOF

###############################################################################
# Toolbar
###############################################################################

section "Creating Toolbar"

write_file "$ROOT/components/toolbar/StudioToolbar.tsx" <<'EOF'
export function StudioToolbar() {
    return (
        <header className="flex h-14 items-center justify-between border-b px-4">

            <h1 className="font-semibold">
                ERP Studio
            </h1>

            <div className="text-sm text-muted-foreground">
                Sprint 1 Foundation
            </div>

        </header>
    )
}
EOF

###############################################################################
# Completed
###############################################################################

section "Sprint 1 Final Part 1D"

echo ""
echo "Studio Foundation completed."
echo ""
echo "Continue with Sprint 2."