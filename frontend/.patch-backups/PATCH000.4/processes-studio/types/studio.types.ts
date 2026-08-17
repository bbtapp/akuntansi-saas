export type StudioSelection =
    | "appearance"
    | "layout"
    | "navigation"
    | "workspace"
    | "dashboard"
    | "permission"
    | "modules"
    | "theme"

export interface StudioState {

    selection: StudioSelection

    preview: boolean

    dirty: boolean

}

export interface StudioContextValue {

    state: StudioState

    setSelection(
        selection: StudioSelection
    ): void

}
