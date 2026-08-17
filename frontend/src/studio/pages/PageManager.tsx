import { useEffect, useMemo, useState } from "react";
import { useNavigate } from "@tanstack/react-router";
import { PageCreator } from "./PageCreator";
import { setActivePageId } from "./page-studio.bridge";
import {
  getPages,
  subscribePages,
} from "./page.store";

interface PageManagerProps {
  onOpenPage?: (pageId: string) => void;
}

export function PageManager({
  onOpenPage,
}: PageManagerProps) {
  const navigate = useNavigate();
  const [pages, setPages] = useState(() => getPages());
  const [creatorOpen, setCreatorOpen] = useState(false);
  const [search, setSearch] = useState("");
  const [moduleFilter, setModuleFilter] = useState("all");

  useEffect(() => {
    return subscribePages(() => {
      setPages([...getPages()]);
    });
  }, []);

  const modules = useMemo(() => {
    const values = new Set(
      pages
        .map((page) => page.module.trim())
        .filter(Boolean),
    );

    return Array.from(values).sort();
  }, [pages]);

  const filteredPages = useMemo(() => {
    const query = search.trim().toLowerCase();

    return pages.filter((page) => {
      const matchesSearch =
        !query ||
        page.name.toLowerCase().includes(query) ||
        page.slug.toLowerCase().includes(query);

      const matchesModule =
        moduleFilter === "all" ||
        page.module === moduleFilter;

      return matchesSearch && matchesModule;
    });
  }, [pages, search, moduleFilter]);

  const groupedPages = useMemo(() => {
    const groups = new Map<string, typeof filteredPages>();

    for (const page of filteredPages) {
      const moduleName = page.module.trim() || "Other";
      const existing = groups.get(moduleName) ?? [];

      groups.set(moduleName, [...existing, page]);
    }

    return Array.from(groups.entries()).sort(([a], [b]) =>
      a.localeCompare(b),
    );
  }, [filteredPages]);

  return (
    <div className="min-h-full bg-background">
      <div className="mx-auto w-full max-w-7xl p-6">
        <div className="mb-6 flex flex-wrap items-center justify-between gap-4">
          <div>
            <h1 className="text-2xl font-semibold">
              Pages
            </h1>
            <p className="mt-1 text-sm text-muted-foreground">
              Kelola halaman yang dapat dibuka dan diedit di Studio.
            </p>
          </div>

          <button
            type="button"
            onClick={() => setCreatorOpen(true)}
            className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90"
          >
            + Tambah Page
          </button>
        </div>

        <div className="mb-5 flex flex-wrap gap-3">
          <input
            value={search}
            onChange={(event) => setSearch(event.target.value)}
            placeholder="Search Page..."
            className="h-10 min-w-[240px] flex-1 rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
          />

          <select
            value={moduleFilter}
            onChange={(event) =>
              setModuleFilter(event.target.value)
            }
            className="h-10 min-w-[180px] rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
          >
            <option value="all">Semua Module</option>
            {modules.map((moduleName) => (
              <option key={moduleName} value={moduleName}>
                {moduleName}
              </option>
            ))}
          </select>
        </div>

        {pages.length === 0 ? (
          <div className="rounded-xl border border-dashed p-12 text-center">
            <div className="text-lg font-medium">
              Belum ada Page
            </div>
            <p className="mt-1 text-sm text-muted-foreground">
              Buat Blank Page atau mulai dari Template.
            </p>

            <button
              type="button"
              onClick={() => setCreatorOpen(true)}
              className="mt-5 rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground"
            >
              + Tambah Page
            </button>
          </div>
        ) : filteredPages.length === 0 ? (
          <div className="rounded-xl border border-dashed p-10 text-center">
            <div className="font-medium">
              Page tidak ditemukan
            </div>
            <p className="mt-1 text-sm text-muted-foreground">
              Ubah pencarian atau filter module.
            </p>
          </div>
        ) : (
          <div className="space-y-6">
            {groupedPages.map(([moduleName, modulePages]) => (
              <section key={moduleName}>
                <div className="mb-2 text-sm font-semibold text-muted-foreground">
                  {moduleName}
                </div>

                <div className="overflow-hidden rounded-xl border">
                  <div className="divide-y">
                    {modulePages.map((page) => (
                      <button
                        key={page.id}
                        type="button"
                        onClick={() => {
                          setActivePageId(page.id);
                          onOpenPage?.(page.id);
                          void navigate({ to: "/studio" });
                        }}
                        className="flex w-full items-center justify-between gap-4 px-4 py-3 text-left transition hover:bg-muted/40"
                      >
                        <div className="min-w-0">
                          <div className="truncate font-medium">
                            {page.name}
                          </div>

                          <div className="mt-0.5 truncate text-xs text-muted-foreground">
                            /{page.slug}
                          </div>
                        </div>

                        <div className="flex shrink-0 items-center gap-2">
                          <span className="rounded-full border px-2 py-0.5 text-xs">
                            {page.creationMode === "template"
                              ? "Template"
                              : "Blank"}
                          </span>

                          <span className="text-xs text-muted-foreground">
                            {page.componentTree.length} component
                          </span>
                        </div>
                      </button>
                    ))}
                  </div>
                </div>
              </section>
            ))}
          </div>
        )}
      </div>

      <PageCreator
        open={creatorOpen}
        onClose={() => setCreatorOpen(false)}
      />
    </div>
  );
}
