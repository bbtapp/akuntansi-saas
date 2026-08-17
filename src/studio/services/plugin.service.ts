import type {
  StudioPlugin,
  StudioState,
} from "../types";

import {
  installPlugin,
  initializePlugin,
  activatePlugin,
  deactivatePlugin,
  disposePlugin,
} from "../plugins";

export async function installStudioPlugin(
  state: StudioState,
  plugin: StudioPlugin,
): Promise<StudioState> {

  await installPlugin(plugin);

  return state;

}

export async function initializeStudioPlugin(
  state: StudioState,
  id: string,
): Promise<StudioState> {

  await initializePlugin(id);

  return state;

}

export async function activateStudioPlugin(
  state: StudioState,
  id: string,
): Promise<StudioState> {

  await activatePlugin(id);

  return state;

}

export async function deactivateStudioPlugin(
  state: StudioState,
  id: string,
): Promise<StudioState> {

  await deactivatePlugin(id);

  return state;

}

export async function disposeStudioPlugin(
  state: StudioState,
  id: string,
): Promise<StudioState> {

  await disposePlugin(id);

  return state;

}
