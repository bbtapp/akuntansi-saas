export interface StudioWindow {

  id: string;

  workspaceId: string;

  title: string;

  focused: boolean;

}

export interface WindowState {

  windows: readonly StudioWindow[];

  activeWindowId: string | null;

}
