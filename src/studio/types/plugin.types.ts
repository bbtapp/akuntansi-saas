import type { StudioPlugin } from "../plugins";

export interface PluginState {
  plugins: Record<string, StudioPlugin>;
}
