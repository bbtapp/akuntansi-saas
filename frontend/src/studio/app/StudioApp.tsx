import { useState } from "react";

import { StudioProvider } from "../state";

import { StudioLayout } from "./StudioLayout";

import { Explorer } from "../components/explorer";
import { Preview } from "../components/preview";
import { StudioToolbar } from "../components/toolbar";
import { ERPTemplateSwitcher } from "../components/erp/ERPTemplateSwitcher";
import { ComponentLibrary } from "../components/erp/ComponentLibrary";
import { BuilderToolbar } from "../components/erp/BuilderToolbar";
import { ERPInspector } from "../components/erp/ERPInspector";
import { getActivePage } from "../pages/page-studio.bridge";

export function StudioApp() {
  const [previewFocus, setPreviewFocus] =
    useState(false);

  const activePage = getActivePage();

  function togglePreviewFocus() {
    setPreviewFocus(
      (current) => !current,
    );
  }

  return (
    <StudioProvider
      initialComponents={activePage?.componentTree}
    >
      <div
        className={[
          "flex min-h-0 flex-col overflow-hidden",
          previewFocus
            ? "fixed inset-0 z-[100] h-screen w-screen bg-background"
            : "h-screen",
        ].join(" ")}
      >
        {!previewFocus && !activePage && <ERPTemplateSwitcher />}

        {!previewFocus && <BuilderToolbar />}

        <div className="min-h-0 min-w-0 flex-1 overflow-hidden">
          <StudioLayout
            previewFocus={previewFocus}
            toolbar={<StudioToolbar />}
            explorer={
              <div className="flex h-full min-h-0 flex-col">
                <ComponentLibrary />

                <div className="min-h-0 flex-1 overflow-auto">
                  <Explorer />
                </div>
              </div>
            }
            preview={
              <Preview
                previewFocus={previewFocus}
                onToggleFocus={togglePreviewFocus}
              />
            }
            inspector={<ERPInspector />}
          />
        </div>
      </div>
    </StudioProvider>
  );
}
