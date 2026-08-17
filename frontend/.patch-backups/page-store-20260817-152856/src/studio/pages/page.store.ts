import type { StudioPage } from "./page.types";
import { loadPages, savePages } from "./page.persistence";

let pages: StudioPage[] = loadPages();

const listeners = new Set<() => void>();

function emit(): void {
  listeners.forEach((listener) => listener());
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
  emit();

  return page;
}

export function updatePage(
  id: string,
  update: Partial<Omit<StudioPage, "id">>,
): StudioPage | undefined {
  let updatedPage: StudioPage | undefined;

  pages = pages.map((page) => {
    if (page.id !== id) {
      return page;
    }

    updatedPage = {
      ...page,
      ...update,
    };

    return updatedPage;
  });

  if (!updatedPage) {
    return undefined;
  }

  persist();
  emit();

  return updatedPage;
}

export function deletePage(id: string): boolean {
  const nextPages = pages.filter((page) => page.id !== id);

  if (nextPages.length === pages.length) {
    return false;
  }

  pages = nextPages;
  persist();
  emit();

  return true;
}

export function subscribePages(listener: () => void): () => void {
  listeners.add(listener);

  return () => {
    listeners.delete(listener);
  };
}

export function resetPages(): void {
  pages = [];
  persist();
  emit();
}
