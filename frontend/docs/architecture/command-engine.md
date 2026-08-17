# Command Engine v1.0

Status:
- FROZEN

## Purpose

The Command Engine is the single entry point for every
state-changing operation inside Studio.

## Flow

UI
 ↓
useCommand()
 ↓
dispatch()
 ↓
Reducer
 ↓
Command Service
 ↓
Command Bus
 ↓
Command Registry
 ↓
Command Handler

## Responsibilities

### Command

Serializable data only.

Allowed:

- id
- type
- label
- timestamp
- payload

No executable logic.

---

### Command Service

Responsible for:

- validation
- orchestration
- history coordination
- invoking Command Bus

Must NOT contain domain logic.

---

### Command Bus

Responsible for routing commands
to the correct handler.

Must NOT contain business rules.

---

### Command Registry

Maps command types to handlers.

Example:

rename-component
delete-component
move-component

---

### Command Handler

Responsible for executing
one specific command.

Must delegate domain rules
to the corresponding domain service.

---

### History Service

Responsible only for:

- undo stack
- redo stack
- stack policies

Must NOT execute commands.

---

## Rules

Reducers must remain thin.

React components must never call handlers directly.

All mutations must pass through useCommand().

Shortcut Engine, Toolbar,
Menu, Plugin, and Command Palette
must all use the same Command Engine.

