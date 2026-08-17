import {
  CoreEngine,
  WorkspaceEngine,
} from "../engines"

import type {
  EngineManifest,
} from "../manifests"

export const defaultManifests:
  EngineManifest[] = [
    {
      id: "core",
      name: "Core Engine",
      version: "1.0.0",
      description:
        "Platform core lifecycle engine",
      enabled: true,
      dependsOn: [],
      engine: new CoreEngine(),
    },
    {
      id: "workspace",
      name: "Workspace Engine",
      version: "1.0.0",
      description:
        "Platform workspace lifecycle engine",
      enabled: true,
      dependsOn: [
        "core",
      ],
      engine: new WorkspaceEngine(),
    },
  ]
