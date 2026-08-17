import {
  useCallback,
  useMemo,
} from "react"

import { useStudio } from "./useStudio"

import { findNode } from "../services/explorer.service"
import { toggleSection as resolveToggleSection } from "../services/inspector.service"
import { resolveInspectorSections } from "../services/property-resolver.service"

export function useInspector() {
  const { state, dispatch } = useStudio()

  const selectedNode = useMemo(() => {
    if (!state.explorer.selectedId) {
      return undefined
    }

    return findNode(
      state.explorer.tree,
      state.explorer.selectedId,
    )
  }, [
    state.explorer.tree,
    state.explorer.selectedId,
  ])

  const sections = useMemo(() => {
    const resolved = resolveInspectorSections(
      selectedNode,
    )

    return resolved.map((section) => ({
      ...section,
      collapsed:
        state.inspector.activeSection === null
          ? section.collapsed
          : state.inspector.activeSection !== section.id,
    }))
  }, [
    selectedNode,
    state.inspector.activeSection,
  ])

  const toggleSection = useCallback(
    (id: string) => {
      const next = resolveToggleSection(
        state.inspector.activeSection,
        id,
      )

      dispatch({
        type: "SET_INSPECTOR_SECTION",
        payload: next,
      })
    },
    [
      dispatch,
      state.inspector.activeSection,
    ],
  )

  const updateProperty = useCallback(
    (
      propertyId: string,
      value: unknown,
    ) => {
      if (state.inspector.readonly) {
        return
      }

      dispatch({
        type: "UPDATE_INSPECTOR_PROPERTY",
        payload: {
          propertyId,
          value,
        },
      })
    },
    [
      dispatch,
      state.inspector.readonly,
    ],
  )

  return {
    sections,
    activeSection: state.inspector.activeSection,
    selectedProperty: state.inspector.selectedProperty,
    readonly: state.inspector.readonly,
    dirty: state.inspector.dirty,

    toggleSection,
    updateProperty,

    dispatch,
  }
}
