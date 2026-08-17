import {
  useMemo,
} from "react";

import type {
  PreviewComponent,
} from "../../types";

import { useStudio } from "../../hooks/useStudio";

function findNode(
  nodes: PreviewComponent[],
  id: string | null,
): PreviewComponent | null {
  if (!id) return null;

  for (const node of nodes) {
    if (node.id === id) {
      return node;
    }

    const child = findNode(
      node.children,
      id,
    );

    if (child) {
      return child;
    }
  }

  return null;
}

export function ERPInspector() {
  const { state, dispatch } = useStudio();

  const node = useMemo(
    () =>
      findNode(
        state.preview.components,
        state.preview.selectedComponentId,
      ),
    [
      state.preview.components,
      state.preview.selectedComponentId,
    ],
  );

  function update(
    propertyId: string,
    value: string,
  ) {
    dispatch({
      type: "UPDATE_INSPECTOR_PROPERTY",
      payload: {
        propertyId,
        value,
      },
    });
  }

  if (!node) {
    return (
      <div className="p-4 text-xs text-muted-foreground">
        Pilih component pada Preview untuk mengedit.
      </div>
    );
  }

  const props = node.props;

  return (
    <div className="h-full overflow-y-auto p-3">
      <div className="mb-4">
        <div className="text-sm font-bold">
          {String(
            props.title ??
              props.label ??
              node.type,
          )}
        </div>

        <div className="text-[10px] text-muted-foreground">
          {node.type}
        </div>
      </div>

      <section className="mb-4 rounded-xl border">
        <div className="border-b px-3 py-2 text-[10px] font-bold tracking-widest">
          GENERAL
        </div>

        <div className="space-y-3 p-3">
          <div>
            <label className="mb-1 block text-[10px] font-medium text-muted-foreground">
              Name
            </label>

            <input
              value={String(
                props.title ??
                  props.label ??
                  props.text ??
                  node.type,
              )}
              onChange={(event) =>
                update(
                  props.title !== undefined
                    ? "title"
                    : props.label !== undefined
                      ? "label"
                      : props.text !== undefined
                        ? "text"
                        : "title",
                  event.target.value,
                )
              }
              className="w-full rounded-lg border bg-background px-3 py-2 text-xs outline-none focus:ring-2 focus:ring-primary/30"
            />
          </div>

          <div>
            <label className="mb-1 block text-[10px] font-medium text-muted-foreground">
              Type
            </label>

            <div className="rounded-lg bg-muted px-3 py-2 text-xs">
              {node.type}
            </div>
          </div>
        </div>
      </section>

      <section className="rounded-xl border">
        <div className="border-b px-3 py-2 text-[10px] font-bold tracking-widest">
          CONTENT
        </div>

        <div className="space-y-3 p-3">
          {Object.entries(props)
            .filter(
              ([key, value]) =>
                typeof value === "string" &&
                key !== "title" &&
                key !== "label",
            )
            .slice(0, 8)
            .map(([key, value]) => (
              <div key={key}>
                <label className="mb-1 block text-[10px] font-medium capitalize text-muted-foreground">
                  {key}
                </label>

                <input
                  value={String(value)}
                  onChange={(event) =>
                    update(
                      key,
                      event.target.value,
                    )
                  }
                  className="w-full rounded-lg border bg-background px-3 py-2 text-xs outline-none focus:ring-2 focus:ring-primary/30"
                />
              </div>
            ))}
        </div>
      </section>
    </div>
  );
}
