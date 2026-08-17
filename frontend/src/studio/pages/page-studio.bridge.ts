import type { StudioPage } from "./page.types";
import { getPageById } from "./page.store";

const ACTIVE_PAGE_KEY = "akuntansi-saas:active-page-id";

export function setActivePageId(pageId: string): void {
  if (typeof window === "undefined") {
    return;
  }

  window.sessionStorage.setItem(ACTIVE_PAGE_KEY, pageId);
}

export function getActivePageId(): string | null {
  if (typeof window === "undefined") {
    return null;
  }

  return window.sessionStorage.getItem(ACTIVE_PAGE_KEY);
}

export function getActivePage(): StudioPage | undefined {
  const pageId = getActivePageId();

  return pageId ? getPageById(pageId) : undefined;
}

export function clearActivePage(): void {
  if (typeof window === "undefined") {
    return;
  }

  window.sessionStorage.removeItem(ACTIVE_PAGE_KEY);
}
