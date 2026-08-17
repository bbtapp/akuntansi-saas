import type {
  PersistenceAdapter,
  PersistenceSnapshot,
} from "./persistence.types";

export const LocalStorageAdapter:

PersistenceAdapter = {

  async load(key) {

    const raw =
      localStorage.getItem(key);

    if (!raw) {

      return null;

    }

    return JSON.parse(raw);

  },

  async save(
    key,
    snapshot,
  ) {

    localStorage.setItem(
      key,
      JSON.stringify(snapshot),
    );

  },

  async remove(
    key,
  ) {

    localStorage.removeItem(key);

  },

  async clear() {

    localStorage.clear();

  },

};
