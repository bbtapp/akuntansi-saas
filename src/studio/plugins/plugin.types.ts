export type PluginStatus =
  | "registered"
  | "initialized"
  | "active"
  | "inactive"
  | "disposed";

export interface PluginManifest {
  id: string;
  name: string;
  version: string;
  description?: string;
}

export interface PluginRuntime {
  initialize?(): void | Promise<void>;
  activate?(): void | Promise<void>;
  deactivate?(): void | Promise<void>;
  dispose?(): void | Promise<void>;
}

export interface StudioPlugin {
  manifest: PluginManifest;
  runtime: PluginRuntime;
  status: PluginStatus;
}
