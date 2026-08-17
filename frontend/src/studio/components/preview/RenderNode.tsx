import {
  useRef,
  useState,
} from "react";

import type {
  DragEvent,
  MouseEvent,
  PointerEvent,
} from "react";

import type { PreviewComponent } from "../../types";

import {
  getRenderer,
} from "./registry/component-registry";

import {
  usePreview,
} from "../../hooks";

import {
  useStudio,
} from "../../hooks/useStudio";

interface Props {
  node: PreviewComponent;
  dropTargetId?: string | null;
  dropBefore?: boolean;
  dropPosition?:
    | "top"
    | "bottom"
    | "left"
    | "right"
    | "inside"
    | null;
}

interface ResizeState {
  pointerId: number;
  startX: number;
  startY: number;
  startWidth: number;
  startHeight: number;
}

function numericSize(
  value: unknown,
): number | null {
  if (
    typeof value === "number" &&
    Number.isFinite(value)
  ) {
    return value;
  }

  if (
    typeof value === "string" &&
    value.trim().endsWith("px")
  ) {
    const parsed =
      Number.parseFloat(value);

    return Number.isFinite(parsed)
      ? parsed
      : null;
  }

  return null;
}

function isInteractiveDragTarget(
  target: EventTarget | null,
): boolean {
  if (!(target instanceof HTMLElement)) {
    return false;
  }

  return Boolean(
    target.closest(
      [
        "input",
        "textarea",
        "select",
        "button",
        "a",
        "[contenteditable='true']",
        "[data-preview-resize-handle]",
      ].join(","),
    ),
  );
}

export function RenderNode({
  node,
  dropTargetId = null,
  dropBefore = true,
  dropPosition = null,
}: Props) {
  const {
    selectedComponentId,
    hoveredComponentId,
    selectComponent,
    hoverComponent,
    canvas,
  } = usePreview();

  const { dispatch } = useStudio();

  function startExistingDrag(
    event: DragEvent<HTMLDivElement>,
  ) {
    if (
      node.type === "ERPPage" ||
      node.type === "Column"
    ) {
      event.preventDefault();
      return;
    }

    event.dataTransfer.setData(
      "application/erp-existing-component",
      node.id,
    );

    event.dataTransfer.effectAllowed =
      "move";

    dispatch({
      type: "SELECT_PREVIEW_COMPONENT",
      payload: node.id,
    });
  }

  function handleSelectComponent(
    event: MouseEvent<HTMLDivElement>,
  ) {
    event.stopPropagation();

    dispatch({
      type: "SELECT_PREVIEW_COMPONENT",
      payload: node.id,
    });
  }

  function handleExistingPointerDown(
    event: PointerEvent<HTMLDivElement>,
  ) {
    const target = event.target as HTMLElement;

    if (
      target.closest(
        '[data-preview-resize-handle="true"]',
      )
    ) {
      return;
    }

    dispatch({
      type: "SELECT_PREVIEW_COMPONENT",
      payload: node.id,
    });
  }

  const Renderer =
    getRenderer(node.type)
    ?? getRenderer("__default__");

  const resizeRef =
    useRef<ResizeState | null>(null);

  const [liveSize, setLiveSize] =
    useState<{
      width: number;
      height: number;
    } | null>(null);

  if (!Renderer) {
    return null;
  }

  const selected =
    selectedComponentId === node.id;

  const hovered =
    hoveredComponentId === node.id;

  const resizable =
    node.type !== "ERPPage" &&
    node.type !== "Column";

  function select(
    event: MouseEvent<HTMLDivElement>,
  ) {
    event.stopPropagation();
    selectComponent(node.id);
  }

  function startResize(
    event: PointerEvent<HTMLButtonElement>,
  ) {
    if (!resizable) {
      return;
    }

    event.preventDefault();
    event.stopPropagation();

    selectComponent(node.id);

    const wrapper =
      event.currentTarget.parentElement;

    if (!wrapper) {
      return;
    }

    const rect =
      wrapper.getBoundingClientRect();

    const existingWidth =
      numericSize(node.props.width);

    const existingHeight =
      numericSize(node.props.height);

    resizeRef.current = {
      pointerId: event.pointerId,
      startX: event.clientX,
      startY: event.clientY,
      startWidth:
        existingWidth ?? rect.width,
      startHeight:
        existingHeight ?? rect.height,
    };

    event.currentTarget.setPointerCapture(
      event.pointerId,
    );
  }

  function moveResize(
    event: PointerEvent<HTMLButtonElement>,
  ) {
    const current =
      resizeRef.current;

    if (
      !current ||
      current.pointerId !== event.pointerId
    ) {
      return;
    }

    const zoom =
      Math.max(canvas.zoom, 1) / 100;

    const width =
      Math.max(
        80,
        Math.round(
          current.startWidth +
          (event.clientX -
            current.startX) /
            zoom,
        ),
      );

    const height =
      Math.max(
        40,
        Math.round(
          current.startHeight +
          (event.clientY -
            current.startY) /
            zoom,
        ),
      );

    setLiveSize({
      width,
      height,
    });
  }

  function finishResize(
    event: PointerEvent<HTMLButtonElement>,
  ) {
    const current =
      resizeRef.current;

    if (
      !current ||
      current.pointerId !== event.pointerId
    ) {
      return;
    }

    const zoom =
      Math.max(canvas.zoom, 1) / 100;

    const width =
      Math.max(
        80,
        Math.round(
          current.startWidth +
          (event.clientX -
            current.startX) /
            zoom,
        ),
      );

    const height =
      Math.max(
        40,
        Math.round(
          current.startHeight +
          (event.clientY -
            current.startY) /
            zoom,
        ),
      );

    dispatch({
      type: "RESIZE_PREVIEW_COMPONENT",
      payload: {
        id: node.id,
        width: `${width}px`,
        height: `${height}px`,
      },
    });

    resizeRef.current = null;
    setLiveSize(null);

    try {
      event.currentTarget.releasePointerCapture(
        event.pointerId,
      );
    } catch {
      // Pointer capture may already be released.
    }
  }

  const width =
    liveSize?.width ??
    numericSize(node.props.width);

  const height =
    liveSize?.height ??
    numericSize(node.props.height);

  return (
    <div
      data-preview-component-id={node.id}
      data-preview-component-type={node.type}
      draggable={node.type !== "ERPPage"}
      onPointerDown={handleExistingPointerDown}
      onMouseDown={(event) => {
        if (event.button === 0) {
          event.currentTarget.setAttribute(
            "draggable",
            "true",
          );
        }
      }}
      onDragStart={(event) => {
        if (isInteractiveDragTarget(event.target)) {
          event.preventDefault();
          event.stopPropagation();
          return;
        }

        handleExistingPointerDown(
          event as unknown as PointerEvent<HTMLDivElement>,
        );
        startExistingDrag(event);
      }}
      onClick={handleSelectComponent}
      className={[
        "relative cursor-pointer",
        selected
          ? "z-30"
          : hovered
            ? "z-20"
            : "",
      ].join(" ")}
      style={{
        width:
          width !== null
            ? `${width}px`
            : undefined,
        height:
          height !== null
            ? `${height}px`
            : undefined,
      }}
      onPointerDownCapture={(event) => {
        const target =
          event.target as HTMLElement | null;

        if (
          target?.closest(
            "[data-preview-resize-handle]",
          )
        ) {
          return;
        }

        event.stopPropagation();
        selectComponent(node.id);
      }}
      onClickCapture={select}
      onMouseEnter={() =>
        hoverComponent(node.id)
      }
      onMouseLeave={() =>
        hoverComponent(null)
      }
    >
      {dropTargetId === node.id && (
          <>
            {(dropPosition === "top" ||
              dropPosition === "bottom" ||
              !dropPosition) && (
              <div
                className={[
                  "pointer-events-none absolute left-2 right-2 z-[160] h-1 rounded-full bg-primary",
                  dropPosition === "bottom" ||
                  (!dropPosition && !dropBefore)
                    ? "-bottom-1"
                    : "-top-1",
                  "shadow-[0_0_0_3px_hsl(var(--primary)/0.15)]",
                ].join(" ")}
                aria-hidden="true"
              />
            )}

            {dropPosition === "left" && (
              <div
                className="pointer-events-none absolute -left-1 top-2 bottom-2 z-[160] w-1 rounded-full bg-primary shadow-[0_0_0_3px_hsl(var(--primary)/0.15)]"
                aria-hidden="true"
              />
            )}

            {dropPosition === "right" && (
              <div
                className="pointer-events-none absolute -right-1 top-2 bottom-2 z-[160] w-1 rounded-full bg-primary shadow-[0_0_0_3px_hsl(var(--primary)/0.15)]"
                aria-hidden="true"
              />
            )}

            {dropPosition === "inside" && (
              <div
                className="pointer-events-none absolute inset-0 z-[150] rounded-xl bg-primary/5 ring-2 ring-primary ring-inset"
                aria-hidden="true"
              />
            )}
          </>
        )}

      {selected && (
        <div
          className="pointer-events-none absolute inset-0 z-50 rounded-xl ring-2 ring-primary"
          aria-hidden="true"
        />
      )}

      {!selected && hovered && (
        <div
          className="pointer-events-none absolute inset-0 z-40 rounded-xl ring-1 ring-primary/50"
          aria-hidden="true"
        />
      )}

      <Renderer node={node} />

      {selected && resizable && (
        <>
          <div
            className="
              pointer-events-none
              absolute
              -inset-px
              z-[55]
              rounded-xl
              ring-1
              ring-primary/30
            "
            aria-hidden="true"
          />

          <button
            type="button"
            data-preview-resize-handle="true"
            aria-label={`Resize ${node.type}`}
            title="Drag untuk mengubah ukuran"
            className="
              absolute
              bottom-0
              right-0
              z-[200]
              h-7
              w-7
              cursor-nwse-resize
              rounded-md
              border-2
              border-primary
              bg-background
              shadow-lg
              touch-none
              select-none
            "   
            onPointerDown={(event) => {
              event.preventDefault();
              event.stopPropagation();
              startResize(event);
            }}
            onPointerMove={(event) => {
              event.preventDefault();
              event.stopPropagation();
              moveResize(event);
            }}
            onPointerUp={(event) => {
              event.preventDefault();
              event.stopPropagation();
              finishResize(event);
            }}
            onPointerCancel={(event) => {
              event.preventDefault();
              event.stopPropagation();
              finishResize(event);
            }}
            onClick={(event) => {
              event.preventDefault();
              event.stopPropagation();
            }}
            onMouseDown={(event) => {
              event.preventDefault();
              event.stopPropagation();
            }}
            onDragStart={(event) => {
              event.preventDefault();
              event.stopPropagation();
            }}
          >
            <span className="absolute bottom-0.5 right-0.5 h-1.5 w-1.5 border-b-2 border-r-2 border-primary" />
          </button>

          {liveSize && (
            <div
              className="
                pointer-events-none
                absolute
                -top-7
                right-0
                z-[80]
                rounded-md
                bg-primary
                px-2
                py-1
                text-[9px]
                font-semibold
                text-primary-foreground
                shadow-lg
              "
            >
              {liveSize.width} × {liveSize.height}px
            </div>
          )}
        </>
      )}
    </div>
  );
}
