import type { StudioPage } from "./page.types";

const STORAGE_KEY = "akuntansi-saas:studio-pages";

function canUseStorage(): boolean {
  return typeof window !== "undefined" && "localStorage" in window;
}

export function loadPages(): StudioPage[] {
  if (!canUseStorage()) {
    return [];
  }

  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);

    if (!raw) {
      return [];
    }

    const parsed: unknown = JSON.parse(raw);

    if (!Array.isArray(parsed)) {
      return [];
    }

    return parsed as StudioPage[];
  } catch {
    return [];
  }
}

export function savePages(pages: StudioPage[]): void {
  if (!canUseStorage()) {
    return;
  }

  try {
    window.localStorage.setItem(STORAGE_KEY, JSON.stringify(pages));
  } catch {
    // Persistence failure must not break Studio runtime.
  }
}
