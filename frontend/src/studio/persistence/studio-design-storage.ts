import type { PreviewComponent } from "../types";

export interface SavedStudioDesign {
  version: 2;
  templateId: string;
  components: PreviewComponent[];
  savedAt: string;
}

const STORAGE_PREFIX = "studio.design.v2.";
const LAST_TEMPLATE_KEY = "studio.design.v2.last-template";
const LEGACY_STORAGE_KEY = "studio.design.v1";

function getStorageKey(templateId: string) {
  return `${STORAGE_PREFIX}${templateId}`;
}

export function loadLastStudioTemplateId(): string | null {
  try {
    return localStorage.getItem(
      LAST_TEMPLATE_KEY,
    );
  } catch {
    return null;
  }
}

export function loadStudioDesign(
  templateId: string,
): SavedStudioDesign | null {
  try {
    const raw = localStorage.getItem(
      getStorageKey(templateId),
    );

    if (raw) {
      const value = JSON.parse(
        raw,
      ) as SavedStudioDesign;

      if (
        value?.version === 2 &&
        value.templateId === templateId &&
        Array.isArray(value.components)
      ) {
        return value;
      }
    }

    /*
     * Backward compatibility:
     * migrasikan desain V1 jika memang
     * template yang diminta sama.
     */
    const legacyRaw =
      localStorage.getItem(
        LEGACY_STORAGE_KEY,
      );

    if (legacyRaw) {
      const legacy = JSON.parse(
        legacyRaw,
      ) as {
        version?: number;
        templateId?: string;
        components?: PreviewComponent[];
      };

      if (
        legacy?.version === 1 &&
        legacy.templateId === templateId &&
        Array.isArray(legacy.components)
      ) {
        return {
          version: 2,
          templateId,
          components: legacy.components,
          savedAt: new Date().toISOString(),
        };
      }
    }

    return null;
  } catch {
    return null;
  }
}

export function saveStudioDesign(
  templateId: string,
  components: PreviewComponent[],
): void {
  try {
    const value: SavedStudioDesign = {
      version: 2,
      templateId,
      components,
      savedAt: new Date().toISOString(),
    };

    localStorage.setItem(
      getStorageKey(templateId),
      JSON.stringify(value),
    );

    localStorage.setItem(
      LAST_TEMPLATE_KEY,
      templateId,
    );
  } catch {
    /*
     * Persistence tidak boleh
     * merusak Studio UI.
     */
  }
}

export function clearStudioDesign(
  templateId?: string,
): void {
  try {
    if (templateId) {
      localStorage.removeItem(
        getStorageKey(templateId),
      );
      return;
    }

    Object.keys(localStorage)
      .filter((key) =>
        key.startsWith(STORAGE_PREFIX),
      )
      .forEach((key) =>
        localStorage.removeItem(key),
      );
  } catch {
    // Ignore storage errors.
  }
}
