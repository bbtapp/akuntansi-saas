import type {
  PersistenceSnapshot,
} from "./persistence.types";

const snapshots = new Map<
  string,
  PersistenceSnapshot
>();

const MAX_SNAPSHOTS = 50;

const order: string[] = [];

export function addSnapshot(
  key: string,
  snapshot: PersistenceSnapshot,
): void {

  snapshots.set(
    key,
    snapshot,
  );

  order.push(key);

  while (order.length > MAX_SNAPSHOTS) {

    const oldest = order.shift();

    if (!oldest) {
      continue;
    }

    snapshots.delete(oldest);

  }

}

export function getSnapshot(
  key: string,
): PersistenceSnapshot | undefined {

  return snapshots.get(key);

}

export function getSnapshots():

readonly PersistenceSnapshot[] {

  return Array.from(
    snapshots.values(),
  );

}

export function removeSnapshot(
  key: string,
): void {

  snapshots.delete(key);

  const index =
    order.indexOf(key);

  if (index >= 0) {

    order.splice(index, 1);

  }

}

export function clearSnapshots(): void {

  snapshots.clear();

  order.length = 0;

}
