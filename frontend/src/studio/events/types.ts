import type { StudioEvent } from "../types";

export type EventSubscriber =
  (event: StudioEvent) => void;
