import type { PreviewComponent } from "../types/preview.types";

export type PageCreationMode = "blank" | "template";

export interface StudioPage {
  id: string;
  name: string;
  slug: string;
  module: string;
  icon: string;
  status: string;
  creationMode: PageCreationMode;
  templateId: string | null;
  componentTree: PreviewComponent[];
}
