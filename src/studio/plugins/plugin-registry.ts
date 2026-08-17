import type { StudioPlugin } from "./plugin.types";

const registry = new Map<
  string,
  StudioPlugin
>();

export function registerPlugin(
  plugin: StudioPlugin,
): void {

  registry.set(
    plugin.manifest.id,
    plugin,
  );

}

export function unregisterPlugin(
  id: string,
): void {

  registry.delete(id);

}

export function getPlugin(
  id: string,
): StudioPlugin | undefined {

  return registry.get(id);

}

export function hasPlugin(
  id: string,
): boolean {

  return registry.has(id);

}

export function getPlugins(): readonly StudioPlugin[] {

  return Array.from(
    registry.values(),
  );

}

export function clearPlugins(): void {

  registry.clear();

}
