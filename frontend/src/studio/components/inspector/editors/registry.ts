import type { ComponentType } from "react";

import type { InspectorProperty } from "../../../types";

import { TextEditor } from "./TextEditor";

export interface PropertyEditorProps {
  property: InspectorProperty;
}

const registry = new Map<
  InspectorProperty["type"],
  ComponentType<PropertyEditorProps>
>();

registry.set("text", TextEditor);

export function registerPropertyEditor(
  type: InspectorProperty["type"],
  component: ComponentType<PropertyEditorProps>,
) {
  registry.set(type, component);
}

export function getPropertyEditor(
  type: InspectorProperty["type"],
) {
  return registry.get(type);
}
