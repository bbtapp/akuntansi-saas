import type { StudioState } from "../types";

export const getSelection = (state: StudioState) =>
  state.selection;

export const getExpanded = (state: StudioState) =>
  state.expanded;

export const getZoom = (state: StudioState) =>
  state.zoom;

export const getPreview = (state: StudioState) =>
  state.preview;

export const getActivePanel = (state: StudioState) =>
  state.activePanel;
