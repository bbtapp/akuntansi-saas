import type { StudioPage } from "./page.types";
import { loadPages, savePages } from "./page.persistence";

let pages: StudioPage[] = loadPages();

const listeners = new Set<() => void>();

function notify(): void {
  for (const listener of listeners) {
    listener();
  }
}

function persist(): void {
  savePages(pages);
}

export function getPages(): StudioPage[] {
  return pages;
}

export function getPageById(id: string): StudioPage | undefined {
  return pages.find((page) => page.id === id);
}

export function addPage(page: StudioPage): StudioPage {
  pages = [...pages, page];
  persist();
  notify();

  return page;
}

export function updatePage(
  id: string,
  update: Partial<Omit<StudioPage, "id">>,
): StudioPage | undefined {
  const current = getPageById(id);

  if (!current) {
    return undefined;
  }

  const updated: StudioPage = {
    ...current,
    ...update,
  };

  pages = pages.map((page) => (page.id === id ? updated : page));

  persist();
  notify();

  return updated;
}

export function deletePage(id: string): boolean {
  const nextPages = pages.filter((page) => page.id !== id);

  if (nextPages.length === pages.length) {
    return false;
  }

  pages = nextPages;

  persist();
  notify();

  return true;
}

export function subscribePages(listener: () => void): () => void {
  listeners.add(listener);

  return () => {
    listeners.delete(listener);
  };
}
