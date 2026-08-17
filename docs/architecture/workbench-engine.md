# Workbench Engine v1.0

Status:
- FROZEN

## Purpose

Workbench Engine composes the
top-level ERP Studio user interface.

Responsibilities:

- application shell
- toolbar host
- sidebar host
- docking area host
- status bar host
- overlay host
- workspace composition

It is NOT responsible for:

- workspace state
- layout management
- panel rendering
- renderer lookup
- command execution
- plugin lifecycle
- ERP business logic

--------------------------------------------------

Architecture

WorkbenchHost
      ↓
WorkbenchLayout
      ↓
+----------------------------+
| Header                     |
| Toolbar                    |
| Sidebar                    |
| DockingArea                |
| StatusBar                  |
| Overlay                    |
+----------------------------+
      ↓
WorkspaceHost
      ↓
Workspace Engine
      ↓
Layout Engine
      ↓
Renderer Engine

--------------------------------------------------

Internal Components

- WorkbenchHost
- WorkbenchLayout
- DockingArea
- Toolbar
- StatusBar

--------------------------------------------------

Rules

WorkbenchHost is the composition root.

WorkbenchLayout is presentational only.

DockingArea hosts WorkspaceHost.

Toolbar never executes business logic.

StatusBar never owns application state.

Workbench never mutates WorkspaceState.

Workbench never mutates LayoutState.

Workbench communicates only through
public APIs of other engines.

