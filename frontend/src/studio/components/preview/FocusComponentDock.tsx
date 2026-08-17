import {
  useMemo,
  useRef,
  useState,
} from "react";

import type {
  DragEvent,
} from "react";

import {
  studioComponentCatalog,
} from "../erp/component-catalog";

import { useStudio } from "../../hooks/useStudio";

type DockPosition = "bottom" | "left" | "right";

export function FocusComponentDock() {
  const { dispatch } = useStudio();

  const [open, setOpen] =
    useState(false);

  
    const [dockPosition, setDockPosition] =
      useState<DockPosition>("bottom");

const [category, setCategory] =
    useState("All");

  const [componentOrder, setComponentOrder] =
    useState<string[]>(
      () =>
        studioComponentCatalog.map(
          (item) => item.type,
        ),
    );

  const [draggedType, setDraggedType] =
    useState<string | null>(null);

  const [dragOverType, setDragOverType] =
    useState<string | null>(null);

  const sliderRef =
    useRef<HTMLDivElement | null>(null);

  const categories = useMemo(
    () => [
      "All",
      ...Array.from(
        new Set(
          studioComponentCatalog.map(
            (item) => item.category,
          ),
        ),
      ),
    ],
    [],
  );

  const components = useMemo(
    () => {
      const filtered =
        studioComponentCatalog.filter(
          (item) =>
            category === "All" ||
            item.category === category,
        );

      return [...filtered].sort(
        (a, b) =>
          componentOrder.indexOf(a.type) -
          componentOrder.indexOf(b.type),
      );
    },
    [
      category,
      componentOrder,
    ],
  );

  function addComponent(
    type: string,
  ) {
    const definition =
      studioComponentCatalog.find(
        (item) => item.type === type,
      );

    if (!definition) {
      return;
    }

    dispatch({
      type: "ADD_PREVIEW_COMPONENT",
      payload: {
        type: definition.type,
        props: {
          ...definition.defaultProps,
        },
        parentId: null,
      },
    });

    setOpen(false);
  }

  function reorderComponent(
    sourceType: string,
    targetType: string,
  ) {
    if (
      sourceType === targetType
    ) {
      return;
    }

    setComponentOrder(
      (current) => {
        const next = [...current];

        const sourceIndex =
          next.indexOf(sourceType);

        const targetIndex =
          next.indexOf(targetType);

        if (
          sourceIndex === -1 ||
          targetIndex === -1
        ) {
          return current;
        }

        const [moved] =
          next.splice(
            sourceIndex,
            1,
          );

        next.splice(
          targetIndex,
          0,
          moved,
        );

        return next;
      },
    );
  }

  function handleDragStart(
    event: DragEvent<HTMLButtonElement>,
    type: string,
  ) {
    setDraggedType(type);
    setDragOverType(null);

    event.dataTransfer.effectAllowed =
      "copyMove";

    // Digunakan untuk reorder component di dalam Dock.
    event.dataTransfer.setData(
      "application/erp-dock-component",
      type,
    );

    // Digunakan untuk drag component dari Dock
    // langsung ke Canvas Preview.
    event.dataTransfer.setData(
      "application/erp-component",
      type,
    );
  }

  function handleDragOver(
    event: DragEvent<HTMLButtonElement>,
    type: string,
  ) {
    event.preventDefault();

    event.dataTransfer.dropEffect =
      "move";

    if (
      draggedType &&
      draggedType !== type
    ) {
      setDragOverType(type);
    }
  }

  function handleDrop(
    event: DragEvent<HTMLButtonElement>,
    type: string,
  ) {
    event.preventDefault();

    const source =
      draggedType ||
      event.dataTransfer.getData(
        "application/erp-dock-component",
      );

    if (source) {
      reorderComponent(
        source,
        type,
      );
    }

    setDraggedType(null);
    setDragOverType(null);
  }

  function handleDragEnd() {
    setDraggedType(null);
    setDragOverType(null);
  }

  function scroll(
    direction: "left" | "right",
  ) {
    sliderRef.current?.scrollBy({
      left:
        direction === "left"
          ? -320
          : 320,
      behavior: "smooth",
    });
  }

  return (
    <>
      {!open && (
        <button
          type="button"
          onClick={() => setOpen(true)}
          className="
            absolute
            bottom-6
            right-6
            z-[80]
            flex
            items-center
            gap-2
            rounded-full
            border
            bg-background
            px-4
            py-2.5
            text-xs
            font-semibold
            shadow-xl
            transition
            hover:-translate-y-0.5
            hover:bg-muted
          "
        >
          <span className="text-base">
            ✦
          </span>

          Component
        </button>
      )}

      {open && (
        <div
          className={[
              "absolute z-[80] overflow-hidden rounded-2xl border",
              "bg-background/95 shadow-2xl backdrop-blur",
              dockPosition === "left"
                ? "left-4 top-20 bottom-4 w-[380px]"
                : dockPosition === "right"
                  ? "right-4 top-20 bottom-4 w-[380px]"
                  : "inset-x-4 bottom-4",
            ].join(" ")}
        >
          <div className="flex items-center justify-between border-b px-4 py-2.5">
              <div>
                <div className="text-xs font-bold">
                  Add Component
                </div>

                <div className="text-[10px] text-muted-foreground">
                  Pilih komponen untuk ditambahkan ke Preview
                </div>
              </div>

              <div className="flex items-center gap-1">
                <button
                  type="button"
                  onClick={() => setDockPosition("left")}
                  className={[
                    "rounded-md border px-2 py-1 text-[10px]",
                    dockPosition === "left"
                      ? "bg-primary text-primary-foreground"
                      : "hover:bg-muted",
                  ].join(" ")}
                  title="Dock kiri"
                >
                  ←
                </button>

                <button
                  type="button"
                  onClick={() => setDockPosition("bottom")}
                  className={[
                    "rounded-md border px-2 py-1 text-[10px]",
                    dockPosition === "bottom"
                      ? "bg-primary text-primary-foreground"
                      : "hover:bg-muted",
                  ].join(" ")}
                  title="Dock bawah"
                >
                  ↓
                </button>

                <button
                  type="button"
                  onClick={() => setDockPosition("right")}
                  className={[
                    "rounded-md border px-2 py-1 text-[10px]",
                    dockPosition === "right"
                      ? "bg-primary text-primary-foreground"
                      : "hover:bg-muted",
                  ].join(" ")}
                  title="Dock kanan"
                >
                  →
                </button>

                <button
                  type="button"
                  onClick={() => setOpen(false)}
                  className="rounded-md px-2.5 py-1 text-xs hover:bg-muted"
                  title="Tutup"
                >
                  ×
                </button>
              </div>
            </div>

            <div className="flex items-center gap-1 overflow-x-auto border-b px-4 py-2">
            {categories.map(
              (item) => (
                <button
                  key={item}
                  type="button"
                  onClick={() =>
                    setCategory(item)
                  }
                  className={[
                    "shrink-0 rounded-full border px-3 py-1 text-[10px]",
                    category === item
                      ? "bg-primary text-primary-foreground"
                      : "hover:bg-muted",
                  ].join(" ")}
                >
                  {item}
                </button>
              ),
            )}
          </div>

          <div className="relative">
            <button
              type="button"
              onClick={() =>
                scroll("left")
              }
              className="
                absolute
                left-2
                top-1/2
                z-10
                flex
                h-8
                w-8
                -translate-y-1/2
                items-center
                justify-center
                rounded-full
                border
                bg-background
                shadow-md
              "
              aria-label="Previous components"
            >
              ‹
            </button>

            <div
              ref={sliderRef}
              className="
                flex
                gap-2
                overflow-x-auto
                px-12
                py-3
                scrollbar-thin
              "
            >
              {components.map(
                (item) => {
                  const isDragging =
                    draggedType === item.type;

                  const isDropTarget =
                    dragOverType === item.type &&
                    draggedType !== item.type;

                  return (
                    <button
                      key={item.type}
                      type="button"
                      draggable
                      onDragStart={(event) =>
                        handleDragStart(
                          event,
                          item.type,
                        )
                      }
                      onDragOver={(event) =>
                        handleDragOver(
                          event,
                          item.type,
                        )
                      }
                      onDrop={(event) =>
                        handleDrop(
                          event,
                          item.type,
                        )
                      }
                      onDragEnd={
                        handleDragEnd
                      }
                      onClick={() =>
                        addComponent(
                          item.type,
                        )
                      }
                      title="Klik untuk menambahkan • Drag untuk memindahkan"
                      className={[
                        "group relative w-[150px] shrink-0 rounded-xl border bg-background p-3 text-left transition",
                        "cursor-grab active:cursor-grabbing",
                        "hover:-translate-y-1 hover:border-primary hover:shadow-lg",
                        isDragging
                          ? "scale-95 opacity-40"
                          : "",
                        isDropTarget
                          ? "border-primary ring-2 ring-primary/30"
                          : "",
                      ].join(" ")}
                    >
                      {isDropTarget && (
                        <div
                          className="
                            pointer-events-none
                            absolute
                            -left-1
                            top-2
                            bottom-2
                            w-1
                            rounded-full
                            bg-primary
                          "
                        />
                      )}

                      <div className="mb-2 flex items-center justify-between">
                        <div className="flex h-8 w-8 items-center justify-center rounded-lg bg-muted text-sm font-bold transition group-hover:bg-primary group-hover:text-primary-foreground">
                          +
                        </div>

                        <span className="text-[9px] font-semibold tracking-widest text-muted-foreground opacity-0 transition-opacity group-hover:opacity-100">
                          ⋮⋮
                        </span>
                      </div>

                      <div className="text-xs font-semibold">
                        {item.name}
                      </div>

                      <div className="mt-1 text-[9px] text-muted-foreground">
                        {item.category}
                      </div>

                      <div className="mt-1 line-clamp-2 text-[9px] text-muted-foreground">
                        {item.description}
                      </div>
                    </button>
                  );
                },
              )}
            </div>

            <button
              type="button"
              onClick={() =>
                scroll("right")
              }
              className="
                absolute
                right-2
                top-1/2
                z-10
                flex
                h-8
                w-8
                -translate-y-1/2
                items-center
                justify-center
                rounded-full
                border
                bg-background
                shadow-md
              "
              aria-label="Next components"
            >
              ›
            </button>
          </div>
        </div>
      )}
    </>
  );
}
