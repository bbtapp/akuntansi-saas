import { useMemo } from "react";

import { useStudio } from "./useStudio";

import { findNode } from "../services/explorer.service";
import { resolveInspectorSections } from "../services/property-resolver.service";

export function useInspector() {

  const { state, dispatch } = useStudio();

  const selectedNode = useMemo(() => {

    if (!state.explorer.selectedId) {

      return undefined;

    }

    return findNode(

      state.explorer.tree,

      state.explorer.selectedId,

    );

  }, [

    state.explorer.tree,

    state.explorer.selectedId,

  ]);

  const sections = useMemo(() => {

    return resolveInspectorSections(

      selectedNode,

    );

  }, [selectedNode]);

  return {

    sections,

    activeSection: state.inspector.activeSection,

    selectedProperty: state.inspector.selectedProperty,

    readonly: state.inspector.readonly,

    dirty: state.inspector.dirty,

    dispatch,

  };

}
