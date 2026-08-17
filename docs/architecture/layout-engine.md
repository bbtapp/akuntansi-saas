# Layout Engine v1.0

Status:
- FROZEN

## Purpose

Layout Engine manages the visual
structure of ERP Studio.

It is responsible for:

- split layout
- tab containers
- active tab
- layout tree
- layout import/export

It is NOT responsible for:

- panel rendering
- routing
- permissions
- business logic
- persistence implementation

--------------------------------------------------

Architecture

React
    ↓
useLayout()
    ↓
Layout Service
    ↓
Layout Tree

Internal Components

- Split Engine
- Tab Engine
- Layout Snapshot

--------------------------------------------------

Responsibilities

Layout Hook

Public React API.

Layout Service

Coordinates layout operations.

Split Engine

Handles split creation
and resize logic.

Tab Engine

Handles:

- add tab
- remove tab
- move tab
- reorder tab
- active tab

Layout Snapshot

Exports and imports
layout DTO.

--------------------------------------------------

Rules

Layout Engine never renders panels.

Layout Engine only stores panel IDs.

Layout Engine never accesses
Persistence adapters directly.

Layout Engine exports/imports
layout snapshots only.

React components never modify
LayoutState directly.

