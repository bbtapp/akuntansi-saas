# Renderer Engine v1.0

Status:
- FROZEN

## Purpose

Renderer Engine converts LayoutTab
objects into React UI.

Responsibilities:

- renderer lookup
- lazy loading
- suspense
- error isolation
- renderer integration

It is NOT responsible for:

- layout management
- panel registration
- workspace management
- persistence
- plugin lifecycle
- ERP business logic

--------------------------------------------------

Architecture

Layout Engine
      ↓
LayoutRenderer
      ↓
PanelRenderer
      ↓
Renderer Service
      ↓
Renderer Registry
      ↓
Renderer Loader
      ↓
React.lazy()
      ↓
ErrorBoundary
      ↓
Suspense
      ↓
Panel Component

--------------------------------------------------

Internal Components

- Renderer Registry
- Renderer Service
- PanelRenderer
- LayoutRenderer
- ErrorBoundary

--------------------------------------------------

Rules

Renderer Registry stores loaders only.

Renderer Service resolves loaders.

PanelRenderer creates React.lazy().

Every rendered panel is wrapped
inside Suspense.

Every rendered panel is isolated
by ErrorBoundary.

Layout Engine references panelId only.

Renderer Engine never mutates
LayoutState.

Renderer Engine never accesses
PanelRegistry directly.

