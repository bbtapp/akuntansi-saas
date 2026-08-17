import { useReducer } from "react";

import type { ReactNode } from "react";

import { StudioContext } from "./StudioContext";
import { initialStudioState } from "./studio.store";
import { studioReducer } from "./studio.reducer";

interface Props {

  children: ReactNode;

}

export function StudioProvider({

  children,

}: Props) {

  const [state, dispatch] = useReducer(

    studioReducer,

    initialStudioState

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
