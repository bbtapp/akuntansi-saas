import type { StudioState } from "../types";
import type { StudioAction } from "./studio.actions";

import {
  selectItem,
  clearSelection,
  toggleSelection,
  setSelectionMode,
  openTab,
  closeTab,
  activateTab,
  renameWorkspace,
} from "../services";
import { insertPreviewComponent } from "../services/preview-tree.service";
import {
  updatePreviewComponent,
  removePreviewComponent,
  duplicatePreviewComponent,
  movePreviewComponent,
  movePreviewComponentToLocation,
  insertPreviewComponentToLocation,
} from "../services/preview-tree.service";


import type { PreviewComponent } from "../types";

function updateExplorerNodeProperty(
  nodes: StudioState["explorer"]["tree"],
  selectedId: string | null,
  propertyId: string,
  value: unknown,
): StudioState["explorer"]["tree"] {
  if (!selectedId) {
    return nodes;
  }

  return nodes.map((node) => {
    const children = node.children
      ? updateExplorerNodeProperty(
          node.children,
          selectedId,
          propertyId,
          value,
        )
      : node.children;

    if (node.id !== selectedId) {
      if (children === node.children) {
        return node;
      }

      return {
        ...node,
        children,
      };
    }

    if (propertyId === "name") {
      return {
        ...node,
        children,
        name: String(value ?? ""),
      };
    }

    if (propertyId === "type") {
      return {
        ...node,
        children,
        type: String(value ?? ""),
      };
    }

    return {
      ...node,
      children,
    };
  });
}

function updateComponentProperty(
  nodes: PreviewComponent[],
  selectedId: string | null,
  propertyId: string,
  value: unknown,
): PreviewComponent[] {
  if (!selectedId) {
    return nodes;
  }

  return nodes.map((node) => {
    const children = updateComponentProperty(
      node.children,
      selectedId,
      propertyId,
      value,
    );

    if (node.id !== selectedId) {
      return children === node.children
        ? node
        : {
            ...node,
            children,
          };
    }

    return {
      ...node,
      props: {
        ...node.props,
        [propertyId]: value,
      },
      children,
    };
  });
}

function componentToExplorerNode(
  node: PreviewComponent,
): StudioState["explorer"]["tree"][number] {
  return {
    id: node.id,
    name: String(node.props.title ?? node.type),
    type: node.type,
    children: node.children.map(
      componentToExplorerNode,
    ),
  };
}

function componentsToExplorerTree(
  components: PreviewComponent[],
): StudioState["explorer"]["tree"] {
  return components.map(componentToExplorerNode);
}

export function studioReducer(
  state: StudioState,
  action: StudioAction,
): StudioState {
  switch (action.type) {
    case "LOAD_PREVIEW_TEMPLATE": {
      const components = action.payload.components;

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
          selectedComponentId: null,
          hoveredComponentId: null,
        },

        explorer: {
          ...state.explorer,
          tree: componentsToExplorerTree(components),
          expandedIds: components.map(
            (component) => component.id,
          ),
          selectedId: null,
        },

        selection: clearSelection(state.selection),

        inspector: {
          ...state.inspector,
          selectedProperty: null,
          dirty: false,
        },

        dirty: false,
      };
    }

    case "ADD_LAYOUT_SECTION": {
      const id =
        `section-${Date.now()}-${Math.random()
          .toString(36)
          .slice(2, 6)}`;

      const columns =
        action.payload.columns;

      const children = Array.from(
        { length: columns },
        (_, index) => ({
          id:
            `column-${Date.now()}-${index}-${Math.random()
              .toString(36)
              .slice(2, 5)}`,
          type: "Column",
          props: {
            width:
              `${100 / columns}%`,
            index: index + 1,
          },
          children: [],
        }),
      );

      const section = {
        id,
        type: "Section",
        props: {
          layout: "grid",
          columns,
          gap: 16,
          padding: 16,
        },
        children,
      };

      const components = [
        ...state.preview.components,
        section,
      ];

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
          selectedComponentId: id,
        },

        explorer: {
          ...state.explorer,
          selectedId: id,
        },

        dirty: true,
      };
    }

    case "SET_LAYOUT_COLUMNS": {
      const columns =
        action.payload.columns;

      const components =
        updatePreviewComponent(
          state.preview.components,
          action.payload.id,
          (node) => {
            if (node.type !== "Section") {
              return node;
            }

            const current =
              node.children ?? [];

            const next =
              Array.from(
                { length: columns },
                (_, index) =>
                  current[index] ?? {
                    id:
                      `column-${Date.now()}-${index}-${Math.random()
                        .toString(36)
                        .slice(2, 5)}`,
                    type: "Column",
                    props: {
                      width:
                        `${100 / columns}%`,
                      index: index + 1,
                    },
                    children: [],
                  },
              );

            return {
              ...node,
              props: {
                ...node.props,
                columns,
              },
              children: next,
            };
          },
        );

      return {
        ...state,
        preview: {
          ...state.preview,
          components,
        },
        dirty: true,
      };
    }

    case "SET_LAYOUT_GAP": {
      const components =
        updatePreviewComponent(
          state.preview.components,
          action.payload.id,
          (node) => ({
            ...node,
            props: {
              ...node.props,
              gap: action.payload.gap,
            },
          }),
        );

      return {
        ...state,
        preview: {
          ...state.preview,
          components,
        },
        dirty: true,
      };
    }

    case "SET_LAYOUT_PADDING": {
      const components =
        updatePreviewComponent(
          state.preview.components,
          action.payload.id,
          (node) => ({
            ...node,
            props: {
              ...node.props,
              padding: action.payload.padding,
            },
          }),
        );

      return {
        ...state,
        preview: {
          ...state.preview,
          components,
        },
        dirty: true,
      };
    }

    case "DELETE_PREVIEW_COMPONENT": {
      const components =
        removePreviewComponent(
          state.preview.components,
          action.payload,
        );

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
          selectedComponentId: null,
        },

        explorer: {
          ...state.explorer,
          selectedId: null,
        },

        dirty: true,
      };
    }

    case "DUPLICATE_PREVIEW_COMPONENT": {
      const result =
        duplicatePreviewComponent(
          state.preview.components,
          action.payload,
        );

      return {
        ...state,

        preview: {
          ...state.preview,
          components: result.nodes,
          selectedComponentId:
            result.duplicatedId,
        },

        explorer: {
          ...state.explorer,
          selectedId:
            result.duplicatedId,
        },

        dirty: true,
      };
    }

    case "MOVE_PREVIEW_COMPONENT": {
      const components =
        movePreviewComponent(
          state.preview.components,
          action.payload.id,
          action.payload.direction,
        );

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
        },

        dirty: true,
      };
    }

    case "MOVE_PREVIEW_COMPONENT_TO_LOCATION": {
      const components =
        movePreviewComponentToLocation(
          state.preview.components,
          action.payload.id,
          {
            parentId:
              action.payload.parentId,
            insertBeforeId:
              action.payload.insertBeforeId,
            position:
              action.payload.position,
            targetId:
              action.payload.targetId,
            targetType: null,
          },
        );

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
        },

        explorer: {
          ...state.explorer,
          tree:
            componentsToExplorerTree(
              components,
            ),
        },

        dirty: true,
      };
    }

    case "ADD_PREVIEW_COMPONENT": {
      const id =
        `${action.payload.type.toLowerCase()}-${Date.now()}`;

      const node = {
        id,
        type: action.payload.type,
        props: {
          ...action.payload.props,
        },
        children: [],
      };

      const components =
        insertPreviewComponentToLocation(
          state.preview.components,
          node,
          {
            parentId:
              action.payload.parentId,
            insertBeforeId:
              action.payload.insertBeforeId ?? null,
            position:
              action.payload.position ?? "inside",
            targetId:
              action.payload.parentId ??
              action.payload.parentId ??
              null,
            targetType: null,
          },
        );

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
          selectedComponentId: id,
        },

        explorer: {
          ...state.explorer,
          selectedId: id,
        },

        dirty: true,
      };
    }

    case "SELECT_PREVIEW_COMPONENT": {
      const id = action.payload;

      return {
        ...state,

        preview: {
          ...state.preview,
          selectedComponentId: id,
        },

        explorer: {
          ...state.explorer,
          selectedId: id,
        },
      };
    }

    case "HOVER_PREVIEW_COMPONENT":
      return {
        ...state,

        preview: {
          ...state.preview,
          hoveredComponentId: action.payload,
        },
      };

    case "SET_PREVIEW_ZOOM":
      return {
        ...state,

        preview: {
          ...state.preview,
          canvas: {
            ...state.preview.canvas,
            zoom: Math.max(
              25,
              Math.min(200, action.payload),
            ),
          },
        },
      };

    case "SET_PREVIEW_VIEWPORT":
      return {
        ...state,

        preview: {
          ...state.preview,
          viewport: {
            width: Math.max(
              320,
              action.payload.width,
            ),
            height: Math.max(
              480,
              action.payload.height,
            ),
          },
        },
      };

    case "RESIZE_PREVIEW_COMPONENT": {
      const selectedId =
        action.payload.id;

      return {
        ...state,
        preview: {
          ...state.preview,
          components: updateComponentProperty(
            updateComponentProperty(
              state.preview.components,
              selectedId,
              "width",
              action.payload.width,
            ),
            selectedId,
            "height",
            action.payload.height,
          ),
        },
        dirty: true,
      };
    }

    case "UPDATE_INSPECTOR_PROPERTY": {
      if (
        state.inspector.readonly ||
        !state.explorer.selectedId
      ) {
        return state;
      }

      const selectedId =
        state.explorer.selectedId;

      const tree = updateExplorerNodeProperty(
        state.explorer.tree,
        selectedId,
        action.payload.propertyId,
        action.payload.value,
      );

      const components =
        updateComponentProperty(
          state.preview.components,
          selectedId,
          action.payload.propertyId,
          action.payload.value,
        );

      return {
        ...state,

        preview: {
          ...state.preview,
          components,
        },

        explorer: {
          ...state.explorer,
          tree,
        },

        inspector: {
          ...state.inspector,
          selectedProperty:
            action.payload.propertyId,
          dirty: true,
        },

        dirty: true,
      };
    }

    case "SELECT_ITEM":
      return {
        ...state,
        selection: selectItem(
          state.selection,
          action.payload.item,
          action.payload.source,
        ),
      };

    case "CLEAR_SELECTION":
      return {
        ...state,
        selection: clearSelection(
          state.selection,
        ),
        preview: {
          ...state.preview,
          selectedComponentId: null,
        },
        explorer: {
          ...state.explorer,
          selectedId: null,
        },
      };

    case "TOGGLE_SELECTION":
      return {
        ...state,
        selection: toggleSelection(
          state.selection,
          action.payload,
        ),
      };

    case "SET_SELECTION_MODE":
      return {
        ...state,
        selection: setSelectionMode(
          state.selection,
          action.payload,
        ),
      };

    case "SET_INSPECTOR_SECTION":
      return {
        ...state,
        inspector: {
          ...state.inspector,
          activeSection: action.payload,
        },
      };

    case "WORKSPACE_OPEN_TAB":
      return {
        ...state,
        workspace: openTab(
          state.workspace,
          action.payload,
        ),
      };

    case "WORKSPACE_CLOSE_TAB":
      return {
        ...state,
        workspace: closeTab(
          state.workspace,
          action.payload,
        ),
      };

    case "WORKSPACE_ACTIVATE_TAB":
      return {
        ...state,
        workspace: activateTab(
          state.workspace,
          action.payload,
        ),
      };

    case "WORKSPACE_RENAME":
      return {
        ...state,
        workspace: renameWorkspace(
          state.workspace,
          action.payload,
        ),
      };

    default:
      return state;
  }
}
