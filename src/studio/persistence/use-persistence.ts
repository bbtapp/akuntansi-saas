import {
  loadSnapshot,
  saveSnapshot,
  removeSnapshot,
  clearSnapshots,
} from "./persistence.service";

import type {
  PersistenceSnapshot,
} from "./persistence.types";

export function usePersistence() {

  return {

    load: (
      key: string,
    ) =>
      loadSnapshot(key),

    save: (
      key: string,
      snapshot: PersistenceSnapshot,
    ) =>
      saveSnapshot(
        key,
        snapshot,
      ),

    remove: (
      key: string,
    ) =>
      removeSnapshot(key),

    clear: () =>
      clearSnapshots(),

  };

}
