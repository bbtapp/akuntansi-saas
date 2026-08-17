# Event Engine v1.0

Status:
- FROZEN

## Purpose

Event Engine provides asynchronous communication
between Studio engines.

It is NOT responsible for changing Studio state.

## Architecture

React UI
    ↓
useEvent()
    ↓
dispatch()
    ↓
Reducer
    ↓
Event Service
    ├──────────────┐
    ↓              ↓
Event History   Event Bus
                   ↓
             Event Registry
                   ↓
             Subscribers

## Responsibilities

### Event Bus

- Deliver events
- No subscription management
- No history
- No state mutation

### Event Registry

Responsible for:

- subscribe
- unsubscribe
- getSubscribers
- hasSubscribers

### Event Service

Responsible for:

- validate event
- record history
- publish event

### Event History

Responsible for:

- record events
- expose recent events
- debugging
- observability

Not responsible for:

- undo
- redo
- persistence

### React Hook

useEvent()

Provides public API.

React components never access
Event Bus directly.

### Plugins

Plugins communicate through
Plugin Event API.

Plugins never access Event Registry directly.

## Rules

Events are notifications.

Commands mutate state.

Reducers remain thin.

Business logic belongs to services.

Event History is bounded.

Long-term persistence belongs to
Persistence Engine.

