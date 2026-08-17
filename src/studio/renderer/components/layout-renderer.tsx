import type {
  LayoutTab,
} from "@/studio/layout";

import {
  PanelRenderer,
} from "./panel-renderer";

export interface LayoutRendererProps {

  tab: LayoutTab;

}

export function LayoutRenderer({

  tab,

}: LayoutRendererProps) {

  return (

    <PanelRenderer

      tab={tab}

    />

  );

}
