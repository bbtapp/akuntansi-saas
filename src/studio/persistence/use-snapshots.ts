import {
  addSnapshot,
  getSnapshot,
  getSnapshots,
  removeSnapshot,
  clearSnapshots,
} from "./snapshot-manager";

export function useSnapshots() {

  return {

    add: addSnapshot,

    get: getSnapshot,

    list: getSnapshots,

    remove: removeSnapshot,

    clear: clearSnapshots,

  };

}
