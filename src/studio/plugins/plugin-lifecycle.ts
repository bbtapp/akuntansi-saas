import type {
  PluginStatus,
} from "./plugin.types";

const transitions: Record<
  PluginStatus,
  PluginStatus[]
> = {

  registered: [
    "initialized",
    "disposed",
  ],

  initialized: [
    "active",
    "disposed",
  ],

  active: [
    "inactive",
    "disposed",
  ],

  inactive: [
    "active",
    "disposed",
  ],

  disposed: [],

};

export function canTransition(

  from: PluginStatus,

  to: PluginStatus,

): boolean {

  return transitions[from].includes(to);

}

export function transitionPlugin(

  current: PluginStatus,

  next: PluginStatus,

): PluginStatus {

  if (
    !canTransition(
      current,
      next,
    )
  ) {

    throw new Error(
      `Invalid plugin lifecycle transition: ${current} -> ${next}`,
    );

  }

  return next;

}
