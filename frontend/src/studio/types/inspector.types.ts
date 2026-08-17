export interface InspectorProperty {

  id: string;

  key: string;

  label: string;

  type:
    | "text"
    | "number"
    | "boolean"
    | "select"
    | "color";

  value: unknown;

  options?: {

    label: string;

    value: string;

  }[];

}

export interface InspectorSection {

  id: string;

  title: string;

  collapsed: boolean;

  properties: InspectorProperty[];

}

export interface InspectorState {

  activeSection: string | null;

  selectedProperty: string | null;

  dirty: boolean;

  readonly: boolean;

}
