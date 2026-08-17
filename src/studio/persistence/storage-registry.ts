import type {
  PersistenceAdapter,
} from "./persistence.types";

const registry = new Map<
  string,
  PersistenceAdapter
>();

export function registerStorageAdapter(
  name: string,
  adapter: PersistenceAdapter,
): void {

  registry.set(
    name,
    adapter,
  );

}

export function unregisterStorageAdapter(
  name: string,
): void {

  registry.delete(name);

}

export function getStorageAdapter(
  name: string,
): PersistenceAdapter | undefined {

  return registry.get(name);

}

export function hasStorageAdapter(
  name: string,
): boolean {

  return registry.has(name);

}

export function getStorageAdapters():

readonly PersistenceAdapter[] {

  return Array.from(
    registry.values(),
  );

}

export function clearStorageAdapters(): void {

  registry.clear();

}
