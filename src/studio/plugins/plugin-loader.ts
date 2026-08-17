import type {
  StudioPlugin,
} from "./plugin.types";

export async function loadPlugin(
  loader: () => Promise<{
    default: StudioPlugin;
  }>,
): Promise<StudioPlugin> {

  const module = await loader();

  return module.default;

}
