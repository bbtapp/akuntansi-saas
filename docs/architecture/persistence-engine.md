# Persistence Engine v1.0

Status:
- FROZEN

## Purpose

Persistence Engine provides a unified
storage abstraction for ERP Studio.

It is responsible for:

- loading data
- saving data
- snapshot management
- storage abstraction

It is NOT responsible for:

- business logic
- UI rendering
- reducer mutations
- command execution

--------------------------------------------------

Architecture

React
    ↓
usePersistence()
    ↓
Persistence Service
    ↓
Storage Registry
    ↓
Persistence Adapter

Internal Components

- Auto Save
- Snapshot Manager

--------------------------------------------------

Responsibilities

Persistence Hook

Public React API.

Persistence Service

Coordinates persistence operations.

Storage Registry

Resolves storage adapters.

Storage Adapter

Provides implementation for:

- LocalStorage
- IndexedDB
- SQLite
- REST API
- PostgreSQL

Snapshot Manager

Maintains snapshot history.

Auto Save

Schedules save operations.

--------------------------------------------------

Rules

Persistence Service never accesses
storage implementations directly.

All persistence goes through
Storage Registry.

React components never access
Storage Registry directly.

Snapshot Manager is internal.

Auto Save is optional.

Persistence events notify other engines.

