export type WorkspacePanelPosition =
  | "left"
  | "right"
  | "top"
  | "bottom"
  | "center";

export interface WorkspaceResource {
  id: string;
  type: string;
}

export interface WorkspaceTab {
  id: string;
  title: string;
  resource: WorkspaceResource;
  dirty: boolean;
  closable: boolean;
}

export interface WorkspacePanel {
  id: string;
  position: WorkspacePanelPosition;
  visible: boolean;
  size: number;
}

export interface WorkspaceLayout {
  panels: WorkspacePanel[];
}

export interface WorkspaceSession {
  activeTabId: string | null;
  tabs: WorkspaceTab[];
  layout: WorkspaceLayout;
}

export interface Workspace {
  id: string;
  name: string;
}

export interface WorkspaceState {

  activeWorkspaceId: string | null;

  workspaces: Record<string, Workspace>;

  sessions: Record<string, WorkspaceSession>;

}
