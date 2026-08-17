import { useMemo } from "react";

import { useStudio } from "./useStudio";

import { filterTree } from "../services/search.service";

export function useExplorer() {

  const {

    state,

    dispatch,

  } = useStudio();

  const tree = useMemo(() => {

    return filterTree(

      state.explorer.tree,

      state.explorer.search,

    );

  }, [

    state.explorer.tree,

    state.explorer.search,

  ]);

  return {

    tree,

    dispatch,

    selectedId: state.explorer.selectedId,

    expandedIds: state.explorer.expandedIds,

  };

}
