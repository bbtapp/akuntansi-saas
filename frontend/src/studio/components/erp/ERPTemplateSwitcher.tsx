import {
  useEffect,
  useRef,
  useState,
} from "react";

import {
  erpTemplates,
  getERPTemplate,
  type ERPTemplateId,
} from "../../templates/erp-templates";

import { useStudio } from "../../hooks/useStudio";

import {
  loadLastStudioTemplateId,
  loadStudioDesign,
  saveStudioDesign,
} from "../../persistence/studio-design-storage";

export function ERPTemplateSwitcher() {
  const { state, dispatch } = useStudio();

  const [templateId, setTemplateId] =
    useState<ERPTemplateId>(
      "sales-transaction",
    );

  const [saveStatus, setSaveStatus] =
    useState<
      "idle" | "saving" | "saved"
    >("idle");

  const restoredRef =
    useRef(false);

  /*
   * Restore desain terakhir saat Studio
   * pertama kali dibuka.
   */
  useEffect(() => {
    if (restoredRef.current) {
      return;
    }

    restoredRef.current = true;

    const lastTemplateId =
      loadLastStudioTemplateId();

    const validLastTemplate =
      lastTemplateId &&
      erpTemplates.some(
        (template) =>
          template.id === lastTemplateId,
      )
        ? (lastTemplateId as ERPTemplateId)
        : "sales-transaction";

    const template =
      getERPTemplate(
        validLastTemplate,
      );

    const saved =
      loadStudioDesign(
        validLastTemplate,
      );

    setTemplateId(
      validLastTemplate,
    );

    dispatch({
      type: "LOAD_PREVIEW_TEMPLATE",
      payload: {
        templateId: template.id,
        components:
          saved?.components ??
          template.components,
      },
    });

    if (saved) {
      setSaveStatus("saved");
    }
  }, [dispatch]);

  /*
   * Auto-save setiap kali desain berubah.
   * Yang disimpan hanya template aktif.
   */
  useEffect(() => {
    if (
      !restoredRef.current ||
      !state.dirty
    ) {
      return;
    }

    setSaveStatus("saving");

    saveStudioDesign(
      templateId,
      state.preview.components,
    );

    setSaveStatus("saved");
  }, [
    templateId,
    state.dirty,
    state.preview.components,
  ]);

  function applyTemplate(
    id: ERPTemplateId,
  ) {
    const template =
      getERPTemplate(id);

    setTemplateId(id);
    setSaveStatus("idle");

    const saved =
      loadStudioDesign(id);

    dispatch({
      type: "LOAD_PREVIEW_TEMPLATE",
      payload: {
        templateId: template.id,
        components:
          saved?.components ??
          template.components,
      },
    });

    if (saved) {
      setSaveStatus("saved");
    }
  }

  function saveNow() {
    saveStudioDesign(
      templateId,
      state.preview.components,
    );

    setSaveStatus("saved");
  }

  const activeTemplate =
    getERPTemplate(templateId);

  return (
    <div className="flex min-w-0 shrink-0 items-center gap-3 border-b bg-background px-4 py-2">
      <div className="shrink-0 text-xs font-bold tracking-wide">
        ERP STUDIO
      </div>

      <select
        value={templateId}
        onChange={(event) =>
          applyTemplate(
            event.target.value as ERPTemplateId,
          )
        }
        className="
          min-w-0
          max-w-[220px]
          rounded-lg
          border
          bg-background
          px-3
          py-1.5
          text-xs
          font-medium
          outline-none
        "
      >
        {erpTemplates.map(
          (template) => (
            <option
              key={template.id}
              value={template.id}
            >
              {template.name}
            </option>
          ),
        )}
      </select>

      <div className="hidden min-w-0 truncate text-xs text-muted-foreground sm:block">
        {activeTemplate.description}
      </div>

      <div className="ml-auto flex shrink-0 items-center gap-2">
        {saveStatus === "saving" && (
          <span className="rounded-full bg-muted px-2.5 py-1 text-[10px] font-semibold text-muted-foreground">
            Saving...
          </span>
        )}

        {saveStatus === "saved" && (
          <span className="rounded-full bg-emerald-500/10 px-2.5 py-1 text-[10px] font-semibold text-emerald-700 dark:text-emerald-300">
            ✓ Saved
          </span>
        )}

        {state.dirty && (
          <span className="rounded-full bg-amber-500/10 px-2.5 py-1 text-[10px] font-semibold text-amber-700 dark:text-amber-300">
            Modified
          </span>
        )}

        <button
          type="button"
          onClick={saveNow}
          className="
            rounded-lg
            border
            bg-background
            px-3
            py-1.5
            text-xs
            font-semibold
            shadow-sm
            transition
            hover:bg-muted
          "
          title="Simpan desain sekarang"
        >
          Simpan
        </button>
      </div>
    </div>
  );
}
