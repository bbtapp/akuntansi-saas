import type { StudioState } from "../types"

export const getSelection = (state: StudioState) =>
  state.selection

export const getExplorer = (state: StudioState) =>
  state.explorer

export const getExpanded = (state: StudioState) =>
  state.explorer.expandedIds

export const getPreview = (state: StudioState) =>
  state.preview

export const getZoom = (state: StudioState) =>
  state.preview.canvas.zoom

export const getActivePanel = (state: StudioState) =>
  state.activePanel
