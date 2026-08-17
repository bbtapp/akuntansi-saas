# Workspace Engine v1.0

Status:
- FROZEN

## Purpose

Workspace Engine manages working contexts,
tabs, and workspace sessions.

It does NOT manage UI layout rendering.

## Architecture

React UI
    ↓
useWorkspace()
    ↓
dispatch()
    ↓
Reducer
    ↓
Workspace Service
    ↓
Workspace State

## Responsibilities

### Workspace

Persistent metadata.

Allowed:

- id
- name

### Workspace Session

Runtime state.

Allowed:

- activeTabId
- tabs
- layout

### Workspace Service

Responsible for:

- open tab
- close tab
- activate tab
- rename workspace

Must NOT contain UI logic.

### Persistence

Workspace Engine delegates
save/restore to the Persistence layer.

### Layout

Workspace Engine owns layout state.

Layout Engine owns layout behavior.

## Rules

React components never mutate state directly.

Reducers remain thin.

Workspace Service contains business logic.

Persistence is implemented through adapters.

Multi-workspace uses:

- activeWorkspaceId
- workspace registry
- session registry

