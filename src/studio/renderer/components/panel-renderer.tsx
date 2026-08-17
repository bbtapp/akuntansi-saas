import {
  lazy,
  Suspense,
  useMemo,
} from "react";

import { rendererService } from "../renderer.service";
import { PanelErrorBoundary } from "./panel-error-boundary";

export interface PanelRendererProps {

  panelId: string;

  fallback?: React.ReactNode;

}

export function PanelRenderer({

  panelId,

  fallback = <>Loading...</>,

}: PanelRendererProps) {

  const loader =
    rendererService.resolve(panelId);

  const Component =
    useMemo(() => {

      if (!loader) {
        return null;
      }

      return lazy(loader);

    }, [loader]);

  if (!Component) {

    return (
      <>
        Unknown panel:
        {" "}
        {panelId}
      </>
    );

  }

  return (

    <PanelErrorBoundary>

      <Suspense
        fallback={fallback}
      >

        <Component />

      </Suspense>

    </PanelErrorBoundary>

  );

}
