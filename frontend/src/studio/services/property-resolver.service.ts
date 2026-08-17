import type {
  ExplorerNode,
  InspectorSection,
} from "../types";

export function resolveInspectorSections(
  node: ExplorerNode | undefined,
): InspectorSection[] {

  if (!node) {
    return [];
  }

  return [
    {
      id: "general",
      title: "General",
      collapsed: false,
      properties: [
        {
          id: "name",
          key: "name",
          label: "Name",
          type: "text",
          value: node.name,
        },
        {
          id: "type",
          key: "type",
          label: "Type",
          type: "text",
          value: node.type,
        },
      ],
    },
  ];

}
