export interface PreviewComponent {

  id: string;

  type: string;

  props: Record<string, unknown>;

  children: PreviewComponent[];

}

export interface PreviewViewport {

  width: number;

  height: number;

}

export type PreviewDevice =
  | "desktop"
  | "tablet"
  | "mobile";

export interface PreviewCanvas {

  zoom: number;

  offsetX: number;

  offsetY: number;

  showGrid: boolean;

  showRuler: boolean;

  snap: boolean;

}

export interface PreviewState {

  components: PreviewComponent[];

  viewport: PreviewViewport;

  canvas: PreviewCanvas;

  device: PreviewDevice;

  selectedComponentId: string | null;

  hoveredComponentId: string | null;

}


export type PreviewLayoutDirection =
  | "row"
  | "column";

export type PreviewLayoutColumns =
  | 1
  | 2
  | 3;

export interface PreviewLayout {
  direction: PreviewLayoutDirection;
  columns: PreviewLayoutColumns;
  gap: number;
  padding: number;
  responsive: boolean;
}
