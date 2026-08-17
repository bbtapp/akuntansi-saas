import { useEffect, useReducer, useRef } from "react";
import type { ReactNode } from "react";

import type { PreviewComponent } from "../types/preview.types";

import { getActivePage } from "../pages/page-studio.bridge";
import { updatePage } from "../pages/page.store";

import { StudioContext } from "./StudioContext";
import { createInitialStudioState } from "./studio.store";
import { studioReducer } from "./studio.reducer";

interface Props {
  children: ReactNode;
  initialComponents?: PreviewComponent[];
}

function cloneComponents(
  components: PreviewComponent[],
): PreviewComponent[] {
  return structuredClone(components);
}

export function StudioProvider({
  children,
  initialComponents,
}: Props) {
  const [state, dispatch] = useReducer(
    studioReducer,
    initialComponents,
    (components) => createInitialStudioState(components),
  );

  const hydratedRef = useRef(false);

  useEffect(() => {
    if (!hydratedRef.current) {
      hydratedRef.current = true;
      return;
    }

    const activePage = getActivePage();

    if (!activePage) {
      return;
    }

    updatePage(activePage.id, {
      componentTree: cloneComponents(
        state.preview.components,
      ),
    });
  }, [state.preview.components]);

  return (
    <StudioContext.Provider
      value={{
        state,
        dispatch,
      }}
    >
      {children}
    </StudioContext.Provider>
  );
}
