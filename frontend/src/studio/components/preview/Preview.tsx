import {
  useCallback,
  useEffect,
  useRef,
} from "react";

import {
  registerDefaultRenderers,
  registerERPRenderers,
} from "./registry";

import {
  PreviewToolbar,
} from "./PreviewToolbar";

import {
  Viewport,
} from "./Viewport";

import {
  FocusComponentDock,
} from "./FocusComponentDock";

import {
  usePreview,
} from "../../hooks";

interface PreviewProps {
  previewFocus: boolean;
  onToggleFocus: () => void;
}

export function Preview({
  previewFocus,
  onToggleFocus,
}: PreviewProps) {
  const {
    device,
    viewport,
    setZoom,
  } = usePreview();

  const viewportRef =
    useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    registerDefaultRenderers();
    registerERPRenderers();
  }, []);

  const getDeviceWidth = useCallback(() => {
    if (device === "mobile") {
      return 390;
    }

    if (device === "tablet") {
      return 768;
    }

    return viewport.width;
  }, [
    device,
    viewport.width,
  ]);

  const fitWidth = useCallback(() => {
    const container =
      viewportRef.current;

    if (!container) {
      return;
    }

    const availableWidth =
      Math.max(
        280,
        container.clientWidth - 48,
      );

    const canvasWidth =
      getDeviceWidth();

    const widthZoom =
      (availableWidth / canvasWidth) * 100;

    /*
     * Fit Width hanya mengikuti lebar Preview.
     * Tinggi Canvas tetap boleh scroll secara vertikal.
     *
     * Minimum 50% membuat component tetap nyaman
     * dilihat dan dipilih pada layar Studio yang sempit.
     */
    const calculatedZoom =
      Math.min(
        100,
        Math.max(
          50,
          widthZoom,
        ),
      );

    const zoom =
      Math.round(calculatedZoom);

    setZoom(zoom);
  }, [
    getDeviceWidth,
    setZoom,
  ]);

  useEffect(() => {
    const container =
      viewportRef.current;

    if (!container) {
      return;
    }

    const observer =
      new ResizeObserver(() => {
        requestAnimationFrame(() => {
          fitWidth();
        });
      });

    observer.observe(container);

    const frame =
      requestAnimationFrame(() => {
        fitWidth();
      });

    return () => {
      cancelAnimationFrame(frame);
      observer.disconnect();
    };
  }, [
    previewFocus,
    fitWidth,
  ]);

  return (
    <div className="
        flex
        h-full
        min-h-0
        min-w-0
        flex-col
        overflow-hidden
        bg-muted/30
      ">
      <PreviewToolbar
        onFitWidth={fitWidth}
        previewFocus={previewFocus}
        onToggleFocus={onToggleFocus}
      />

      <div
        ref={viewportRef}
        className="relative min-h-0 min-w-0 flex-1"
      >
        <Viewport />

        {previewFocus && (
          <FocusComponentDock />
        )}
      </div>
    </div>
  );
}
