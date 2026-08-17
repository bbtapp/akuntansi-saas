export const StudioEvents = {

  SelectionChanged:
    "selection.changed",

  WorkspaceChanged:
    "workspace.changed",

  WorkspaceOpened:
    "workspace.opened",

  WorkspaceClosed:
    "workspace.closed",

  CommandExecuted:
    "command.executed",

  CommandUndone:
    "command.undone",

  CommandRedone:
    "command.redone",

  PreviewUpdated:
    "preview.updated",

  InspectorUpdated:
    "inspector.updated",

} as const;

export type StudioEventType =
  typeof StudioEvents[
    keyof typeof StudioEvents
  ];
