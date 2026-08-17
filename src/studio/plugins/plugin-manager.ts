import type {
  StudioPlugin,
} from "./plugin.types";

import {
  registerPlugin,
  unregisterPlugin,
  getPlugin,
  getPlugins,
} from "./plugin-registry";

export async function installPlugin(
  plugin: StudioPlugin,
): Promise<void> {

  registerPlugin(plugin);

}

export async function initializePlugin(
  id: string,
): Promise<void> {

  const plugin = getPlugin(id);

  if (!plugin) {
    return;
  }

  await plugin.runtime.initialize?.();

  plugin.status = "initialized";

}

export async function activatePlugin(
  id: string,
): Promise<void> {

  const plugin = getPlugin(id);

  if (!plugin) {
    return;
  }

  await plugin.runtime.activate?.();

  plugin.status = "active";

}

export async function deactivatePlugin(
  id: string,
): Promise<void> {

  const plugin = getPlugin(id);

  if (!plugin) {
    return;
  }

  await plugin.runtime.deactivate?.();

  plugin.status = "inactive";

}

export async function disposePlugin(
  id: string,
): Promise<void> {

  const plugin = getPlugin(id);

  if (!plugin) {
    return;
  }

  await plugin.runtime.dispose?.();

  plugin.status = "disposed";

  unregisterPlugin(id);

}

export function listPlugins() {

  return getPlugins();

}
