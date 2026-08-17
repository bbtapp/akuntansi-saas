import { useReducer } from "react";
import type { ReactNode } from "react";

import type { PreviewComponent } from "../types/preview.types";

import { StudioContext } from "./StudioContext";
import { createInitialStudioState } from "./studio.store";
import { studioReducer } from "./studio.reducer";

interface Props {
  children: ReactNode;
  initialComponents?: PreviewComponent[];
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
