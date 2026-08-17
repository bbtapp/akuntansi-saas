import {
  useState,
} from "react";

import type { DragEvent } from "react";

import { usePreview } from "../../hooks";
import { useStudio } from "../../hooks/useStudio";
import { Renderer } from "./Renderer";
import { Overlay } from "./Overlay";

import {
  resolveDropLocation,
  type PreviewDropPosition,
} from "../../services/preview-tree.service";

export function Canvas() {
  const {
    canvas,
    viewport,
    device,
  } = usePreview();

  const { state, dispatch } = useStudio();

  const [dragging, setDragging] =
    useState(false);

  const [dropTargetId, setDropTargetId] =
    useState<string | null>(null);

  const [dropTargetType, setDropTargetType] =
    useState<string | null>(null);

  const [dropPosition, setDropPosition] =
    useState<PreviewDropPosition | null>(
      null,
    );

  const deviceWidth =
    device === "mobile"
      ? 390
      : device === "tablet"
        ? 768
        : viewport.width;

  const deviceHeight =
    device === "mobile"
      ? 844
      : device === "tablet"
        ? 1024
        : viewport.height;

  function getTarget(
    event: DragEvent<HTMLDivElement>,
  ): {
    id: string | null;
    type: string | null;
    position: PreviewDropPosition;
  } {
    const target =
      event.target as HTMLElement;

    const node =
      target.closest(
        "[data-preview-component-id]",
      ) as HTMLElement | null;

    if (!node) {
      return {
        id: null,
        type: null,
        position: "bottom",
      };
    }

    const rect =
      node.getBoundingClientRect();

    const x =
      event.clientX - rect.left;

    const y =
      event.clientY - rect.top;

    const relativeX =
      rect.width > 0
        ? x / rect.width
        : 0.5;

    const relativeY =
      rect.height > 0
        ? y / rect.height
        : 0.5;

    const type =
      node.dataset.previewComponentType ??
      null;

    /*
     * Section dan Column adalah container.
     * Area tengah berarti masuk ke dalam container.
     */
    if (
      (type === "Section" ||
        type === "Column") &&
      relativeX >= 0.25 &&
      relativeX <= 0.75 &&
      relativeY >= 0.25 &&
      relativeY <= 0.75
    ) {
      return {
        id:
          node.dataset.previewComponentId ??
          null,
        type,
        position: "inside",
      };
    }

    /*
     * Gunakan sisi terdekat.
     *
     * Kiri/kanan = horizontal sibling.
     * Atas/bawah = vertical sibling.
     */
    const distanceLeft = relativeX;
    const distanceRight = 1 - relativeX;
    const distanceTop = relativeY;
    const distanceBottom = 1 - relativeY;

    const distances: Array<[
      PreviewDropPosition,
      number,
    ]> = [
      ["left", distanceLeft],
      ["right", distanceRight],
      ["top", distanceTop],
      ["bottom", distanceBottom],
    ];

    distances.sort(
      (a, b) => a[1] - b[1],
    );

    return {
      id:
        node.dataset.previewComponentId ??
        null,
      type,
      position: distances[0][0],
    };
  }

  function isComponentDrag(
    event: DragEvent<HTMLDivElement>,
  ) {
    return (
      event.dataTransfer.types.includes(
        "application/erp-component",
      ) ||
      event.dataTransfer.types.includes(
        "application/erp-existing-component",
      )
    );
  }

  function handleDragEnter(
    event: DragEvent<HTMLDivElement>,
  ) {
    if (!isComponentDrag(event)) return;

    event.preventDefault();
    setDragging(true);
  }

  function handleDragOver(
    event: DragEvent<HTMLDivElement>,
  ) {
    if (!isComponentDrag(event)) return;

    event.preventDefault();
    event.dataTransfer.dropEffect = "copy";

    const target = getTarget(event);

    setDragging(true);
    setDropTargetId(target.id);
    setDropTargetType(target.type);
    setDropPosition(target.position);
  }

  function handleDragLeave(
    event: DragEvent<HTMLDivElement>,
  ) {
    const related =
      event.relatedTarget as Node | null;

    if (
      related &&
      event.currentTarget.contains(related)
    ) {
      return;
    }

    setDragging(false);
    setDropTargetId(null);
    setDropTargetType(null);
  }

  function handleDrop(
    event: DragEvent<HTMLDivElement>,
  ) {
    event.preventDefault();

    const existingId =
      event.dataTransfer.getData(
        "application/erp-existing-component",
      );

    const type =
      event.dataTransfer.getData(
        "application/erp-component",
      );

    const target = getTarget(event);

    setDragging(false);
    setDropTargetId(null);
    setDropTargetType(null);

    if (existingId) {
      const location =
        resolveDropLocation(
          state.preview.components,
          target.id,
          target.position,
        );

      if (
        location.targetId &&
        location.position
      ) {
        dispatch({
          type:
            "MOVE_PREVIEW_COMPONENT_TO_LOCATION",
          payload: {
            id: existingId,
            parentId:
              location.parentId,
            insertBeforeId:
              location.insertBeforeId,
            position:
              location.position,
            targetId:
              location.targetId,
          },
        });
      }

      return;
    }

    if (!type) return;

    const catalog = [
      {
        type: "TextBlock",
        props: { text: "Teks baru" },
      },
      {
        type: "Badge",
        props: { text: "Active" },
      },
      {
        type: "Divider",
        props: {},
      },
      {
        type: "CustomerSelector",
        props: {
          label: "Pelanggan",
          value: "Pilih pelanggan...",
          creditLimit: "Rp0",
          receivable: "Rp0",
        },
      },
      {
        type: "TransactionInfo",
        props: {
          date: "12 Agustus 2026",
          warehouse: "Gudang Utama",
          salesman: "Salesman",
          paymentTerm: "30 Hari",
        },
      },
      {
        type: "ProductTable",
        props: {
          title: "Detail Barang",
          columns: [
            "Barang",
            "Qty",
            "Harga",
            "Diskon",
            "Pajak",
            "Total",
          ],
          items: [],
        },
      },
      {
        type: "PaymentPanel",
        props: {
          method: "Transfer Bank",
          paid: "Rp0",
          due: "Rp0",
        },
      },
      {
        type: "TransactionSummary",
        props: {
          subtotal: "Rp0",
          discount: "Rp0",
          tax: "Rp0",
          total: "Rp0",
        },
      },
      {
        type: "ActionBar",
        props: {
          primary: "Simpan",
          secondary: "Draft",
          cancel: "Batal",
        },
      },
    ];

    const definition =
      catalog.find(
        (item) => item.type === type,
      );

    if (!definition) return;

    const location =
      resolveDropLocation(
        state.preview.components,
        target.id,
        target.position ?? "bottom",
      );

    dispatch({
      type: "ADD_PREVIEW_COMPONENT",
      payload: {
        type: definition.type,
        props: definition.props,
        parentId: location.parentId,
        insertBeforeId:
          location.insertBeforeId,
        position:
          target.position ?? "bottom",
      },
    });
  }

  return (
    <div
      onDragEnter={handleDragEnter}
      onDragLeave={handleDragLeave}
      onDrop={handleDrop}
      onDragOver={handleDragOver}
      className="relative mx-auto"
      style={{
        width: deviceWidth,
        minHeight: deviceHeight,
        transform: `scale(${canvas.zoom / 100})`,
        transformOrigin: "top center",
      }}
    >
      <div
        className={[
          "relative min-h-full overflow-hidden",
          "bg-background shadow-xl",
          "ring-1 ring-border",
        ].join(" ")}
        style={{
          minHeight: deviceHeight,
          backgroundImage: canvas.showGrid
            ? "linear-gradient(to right, hsl(var(--border) / 0.18) 1px, transparent 1px), linear-gradient(to bottom, hsl(var(--border) / 0.18) 1px, transparent 1px)"
            : undefined,
          backgroundSize: "20px 20px",
        }}
      >
        <Renderer
          dropTargetId={dropTargetId}
          dropPosition={dropPosition}
        />

        <Overlay />

        {dragging && (
          <div
            className="pointer-events-none absolute inset-3 z-[100] flex items-start justify-center rounded-2xl border-2 border-dashed border-primary bg-primary/5"
            aria-hidden="true"
          >
            <div className="mt-4 rounded-full bg-primary px-5 py-2 text-xs font-semibold text-primary-foreground shadow-lg">
              {dropPosition === "left"
                ? "Lepaskan di kiri"
                : dropPosition === "right"
                  ? "Lepaskan di kanan"
                  : dropPosition === "top"
                    ? "Lepaskan di atas"
                    : dropPosition === "bottom"
                      ? "Lepaskan di bawah"
                      : dropPosition === "inside"
                        ? "Lepaskan di dalam"
                        : "Lepaskan component di sini"}
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
