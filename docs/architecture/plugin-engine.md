# Plugin Engine v1.0

Status:
- FROZEN

## Purpose

Plugin Engine provides a modular extension system
for ERP Studio.

It manages plugin registration, loading,
activation, deactivation, and lifecycle.

Plugin Engine is NOT responsible for:

- rendering UI
- state mutation
- permissions
- routing

Those responsibilities belong to other engines.

--------------------------------------------------

Architecture

React
    ↓
usePlugin()
    ↓
Plugin Manager
    ↓
Plugin Loader
    ↓
Plugin Lifecycle
    ↓
Plugin Registry

--------------------------------------------------

Responsibilities

Plugin Manager

- orchestrates plugins
- coordinates lifecycle
- delegates loading

Plugin Loader

- dynamic import
- validation
- returns StudioPlugin

Plugin Registry

- register
- unregister
- lookup
- list

Plugin Lifecycle

- validates transitions
- enforces state machine

Plugin Hook

Provides public React API.

React components never access
Plugin Manager directly.

--------------------------------------------------

Rules

Plugins never mutate StudioState directly.

Plugins communicate using:

- Command Engine
- Event Engine

Plugins never access:

- Reducers
- Registries
- Internal services

Lifecycle transitions are validated.

Dynamic loading goes through Plugin Loader.

