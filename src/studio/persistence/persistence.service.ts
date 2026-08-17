import {
  getStorageAdapter,
} from "./storage-registry";

import type {
  PersistenceSnapshot,
} from "./persistence.types";

const DEFAULT_ADAPTER = "default";

function adapter() {

  const storage =
    getStorageAdapter(DEFAULT_ADAPTER);

  if (!storage) {

    throw new Error(
      "No default storage adapter registered.",
    );

  }

  return storage;

}

export async function loadSnapshot(
  key: string,
): Promise<PersistenceSnapshot | null> {

  return adapter().load(key);

}

export async function saveSnapshot(
  key: string,
  snapshot: PersistenceSnapshot,
): Promise<void> {

  await adapter().save(
    key,
    snapshot,
  );

}

export async function removeSnapshot(
  key: string,
): Promise<void> {

  await adapter().remove(key);

}

export async function clearSnapshots(): Promise<void> {

  await adapter().clear();

}
