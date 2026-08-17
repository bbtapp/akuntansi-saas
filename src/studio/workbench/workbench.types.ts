export interface WorkbenchState {

  sidebarVisible: boolean;

  toolbarVisible: boolean;

  statusBarVisible: boolean;

  fullscreen: boolean;

}

export interface WorkbenchRegion {

  id: string;

  visible: boolean;

}

export const WorkbenchRegions = {

  Header: "header",

  Toolbar: "toolbar",

  Sidebar: "sidebar",

  Workspace: "workspace",

  StatusBar: "statusbar",

  Overlay: "overlay",

} as const;

export type WorkbenchRegionId =
  typeof WorkbenchRegions[
    keyof typeof WorkbenchRegions
  ];
