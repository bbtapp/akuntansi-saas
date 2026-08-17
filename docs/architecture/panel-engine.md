# Panel Engine v1.0

Status:
- FROZEN

## Purpose

Panel Engine manages panel definitions
and their lifecycle.

Responsibilities:

- panel registration
- panel lookup
- panel metadata
- dynamic registration
- panel import/export contract

It is NOT responsible for:

- layout structure
- split containers
- workspace management
- persistence implementation
- ERP business logic
- rendering layout

--------------------------------------------------

Architecture

React
    ↓
usePanel()
    ↓
Panel Service
    ↓
Panel Registry
    ↓
Panel Definition

--------------------------------------------------

Internal Components

- Panel Types
- Panel Registry
- Panel Service
- Panel Bootstrap
- Dynamic Registration
- Panel/Layout Integration

--------------------------------------------------

Rules

Panel IDs must be unique.

Panels are registered before use.

Panel Registry stores metadata only.

Panel Engine never renders React directly.

Layout Engine references panelId only.

Panel Engine never mutates LayoutState directly.

Panel Engine exposes public APIs through usePanel().

