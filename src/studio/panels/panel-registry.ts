import type {
  PanelDefinition,
} from "./panel.types";

const registry = new Map<
  string,
  PanelDefinition
>();

export function registerPanel(
  panel: PanelDefinition,
): void {

  registry.set(
    panel.id,
    panel,
  );

}

export function unregisterPanel(
  id: string,
): void {

  registry.delete(id);

}

export function getPanel(
  id: string,
): PanelDefinition | undefined {

  return registry.get(id);

}

export function hasPanel(
  id: string,
): boolean {

  return registry.has(id);

}

export function getPanels():

readonly PanelDefinition[] {

  return Array.from(
    registry.values(),
  );

}

export function clearPanels(): void {

  registry.clear();

}
