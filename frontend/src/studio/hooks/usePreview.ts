import { useCallback, useMemo } from "react";

import { useStudio } from "./useStudio";

import {
  flattenComponents,
  findComponent,
} from "../services/render.service";

export function usePreview() {

  const {
    state,
    dispatch,
  } = useStudio();

  const preview = state.preview;

  const components = useMemo(() => {

    return flattenComponents(
      preview.components,
    );

  }, [
    preview.components,
  ]);

  const selectedComponent = useMemo(() => {

    if (!preview.selectedComponentId) {

      return undefined;

    }

    return findComponent(

      preview.components,

      preview.selectedComponentId,

    );

  }, [

    preview.components,

    preview.selectedComponentId,

  ]);

  const setZoom = useCallback(

    (zoom: number) => {

      dispatch({

        type: "SET_PREVIEW_ZOOM",

        payload: zoom,

      });

    },

    [dispatch],

  );

  const setViewport = useCallback(

    (width: number, height: number) => {

      dispatch({

        type: "SET_PREVIEW_VIEWPORT",

        payload: {

          width,

          height,

        },

      });

    },

    [dispatch],

  );

  const selectComponent = useCallback(

    (id: string | null) => {

      dispatch({

        type: "SELECT_PREVIEW_COMPONENT",

        payload: id,

      });

    },

    [dispatch],

  );

  const hoverComponent = useCallback(

    (id: string | null) => {

      dispatch({

        type: "HOVER_PREVIEW_COMPONENT",

        payload: id,

      });

    },

    [dispatch],

  );

  return {

    viewport: preview.viewport,

    canvas: preview.canvas,

    device: preview.device,

    components,

    selectedComponent,

    selectedComponentId: preview.selectedComponentId,

    hoveredComponentId: preview.hoveredComponentId,

    setZoom,

    setViewport,

    selectComponent,

    hoverComponent,

  };

}
