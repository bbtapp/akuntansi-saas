import { usePreview } from "../../hooks";

interface PreviewToolbarProps {
  onFitWidth: () => void;
  previewFocus: boolean;
  onToggleFocus: () => void;
}

export function PreviewToolbar({
  onFitWidth,
  previewFocus,
  onToggleFocus,
}: PreviewToolbarProps) {
  const {
    device,
    canvas,
    setZoom,
    setViewport,
  } = usePreview();

  function desktop() {
    setViewport(1200, 900);
    setZoom(55);
  }

  function tablet() {
    setViewport(768, 1024);
    setZoom(100);
  }

  function mobile() {
    setViewport(390, 844);
    setZoom(100);
  }

  function zoomOut() {
    setZoom(Math.max(35, canvas.zoom - 10));
  }

  function zoomIn() {
    setZoom(Math.min(150, canvas.zoom + 10));
  }

  function resetZoom() {
    setZoom(100);
  }

  const deviceButton = (
    active: boolean,
  ) =>
    [
      "h-7 shrink-0 rounded-md px-2.5 text-[11px] font-medium transition",
      active
        ? "bg-primary text-primary-foreground"
        : "hover:bg-muted",
    ].join(" ");

  return (
    <div
      className="
        flex
        h-11
        w-full
        min-w-0
        shrink-0
        items-center
        gap-1
        overflow-hidden
        border-b
        bg-background
        px-1.5
      "
    >
      {/* DEVICE */}
      <div className="flex min-w-0 shrink items-center gap-0.5">
        <span
          className="
            hidden
            shrink-0
            px-1
            text-[9px]
            font-bold
            tracking-widest
            text-muted-foreground
            xl:block
          "
        >
          VIEW
        </span>

        <button
          type="button"
          onClick={desktop}
          className={[
            "h-7 min-w-[48px] shrink-0 rounded-md px-1.5 text-[10px] font-medium transition",
            device === "desktop"
              ? "bg-primary text-primary-foreground"
              : "hover:bg-muted",
          ].join(" ")}
        >
          Desktop
        </button>

        <button
          type="button"
          onClick={tablet}
          className={[
            "h-7 min-w-[42px] shrink-0 rounded-md px-1 text-[10px] font-medium transition",
            device === "tablet"
              ? "bg-primary text-primary-foreground"
              : "hover:bg-muted",
          ].join(" ")}
        >
          Tablet
        </button>

        <button
          type="button"
          onClick={mobile}
          className={[
            "h-7 min-w-[46px] shrink-0 rounded-md px-1 text-[10px] font-medium transition",
            device === "mobile"
              ? "bg-primary text-primary-foreground"
              : "hover:bg-muted",
          ].join(" ")}
        >
          Mobile
        </button>
      </div>

      {/* ZOOM */}
      <div className="flex shrink-0 items-center gap-0.5">
        <button
          type="button"
          onClick={zoomOut}
          aria-label="Zoom out"
          title="Zoom out"
          className="
            flex
            h-7
            w-7
            shrink-0
            items-center
            justify-center
            rounded-md
            border
            bg-background
            text-[13px]
            font-medium
            leading-none
            hover:bg-muted
          "
        >
          <span aria-hidden="true">−</span>
        </button>

        <button
          type="button"
          onClick={resetZoom}
          title="Reset zoom"
          className="
            flex
            h-7
            w-[44px]
            shrink-0
            items-center
            justify-center
            rounded-md
            border
            bg-background
            px-1
            text-[10px]
            font-medium
            leading-none
            hover:bg-muted
          "
        >
          {canvas.zoom}%
        </button>

        <button
          type="button"
          onClick={zoomIn}
          aria-label="Zoom in"
          title="Zoom in"
          className="
            flex
            h-7
            w-7
            shrink-0
            items-center
            justify-center
            rounded-md
            border
            bg-background
            text-[13px]
            font-medium
            leading-none
            hover:bg-muted
          "
        >
          <span aria-hidden="true">+</span>
        </button>
      </div>

      {/* ACTIONS */}
      <div className="flex min-w-0 shrink items-center gap-0.5">
        <button
          type="button"
          onClick={onFitWidth}
          title="Sesuaikan preview dengan lebar area"
          className="
            h-7
            min-w-[52px]
            shrink-0
            whitespace-nowrap
            rounded-md
            border
            px-1.5
            text-[9px]
            font-medium
            hover:bg-muted
          "
        >
          Fit Width
        </button>

        <button
          type="button"
          onClick={onToggleFocus}
          title={
            previewFocus
              ? "Kembali ke layout normal"
              : "Perbesar area Preview"
          }
          className={[
            "h-7 min-w-[48px] shrink-0 whitespace-nowrap rounded-md border px-1.5 text-[9px] font-medium",
            previewFocus
              ? "bg-primary text-primary-foreground"
              : "hover:bg-muted",
          ].join(" ")}
        >
          {previewFocus
            ? "Exit Focus"
            : "Focus"}
        </button>
      </div>
    </div>
  )

}
