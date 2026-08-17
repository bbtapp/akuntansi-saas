import { useMemo, useState } from "react";
import {
  createBlankPage,
  createPageFromTemplate,
} from "./page.service";
import { addPage } from "./page.store";
import {
  erpTemplates,
  type ERPTemplate,
} from "../templates/erp-templates";

type CreationMode = "blank" | "template";

interface PageCreatorProps {
  open: boolean;
  onClose: () => void;
  onCreated?: (pageId: string) => void;
}

interface FormState {
  name: string;
  slug: string;
  module: string;
  icon: string;
  status: string;
}

const INITIAL_FORM: FormState = {
  name: "",
  slug: "",
  module: "",
  icon: "",
  status: "active",
};

function slugify(value: string): string {
  return value
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}

export function PageCreator({
  open,
  onClose,
  onCreated,
}: PageCreatorProps) {
  const [mode, setMode] = useState<CreationMode | null>(null);
  const [form, setForm] = useState<FormState>(INITIAL_FORM);
  const [selectedTemplateId, setSelectedTemplateId] =
    useState<ERPTemplate["id"] | null>(null);
  const [error, setError] = useState<string | null>(null);

  const selectedTemplate = useMemo(
    () =>
      erpTemplates.find(
        (template) => template.id === selectedTemplateId,
      ),
    [selectedTemplateId],
  );

  if (!open) {
    return null;
  }

  function closeCreator() {
    setMode(null);
    setForm(INITIAL_FORM);
    setSelectedTemplateId(null);
    setError(null);
    onClose();
  }

  function updateName(name: string) {
    setForm((current) => ({
      ...current,
      name,
      slug:
        current.slug === "" ||
        current.slug === slugify(current.name)
          ? slugify(name)
          : current.slug,
    }));
  }

  function createPage() {
    setError(null);

    if (!form.name.trim()) {
      setError("Nama Page wajib diisi.");
      return;
    }

    if (mode === "template" && !selectedTemplate) {
      setError("Pilih template terlebih dahulu.");
      return;
    }

    try {
      const page =
        mode === "template" && selectedTemplate
          ? createPageFromTemplate({
              name: form.name,
              slug: form.slug,
              module: form.module,
              icon: form.icon,
              status: form.status,
              template: selectedTemplate,
            })
          : createBlankPage({
              name: form.name,
              slug: form.slug,
              module: form.module,
              icon: form.icon,
              status: form.status,
            });

      addPage(page);
      onCreated?.(page.id);
      closeCreator();
    } catch (creationError) {
      setError(
        creationError instanceof Error
          ? creationError.message
          : "Page gagal dibuat.",
      );
    }
  }

  return (
    <div
      className="fixed inset-0 z-[100] flex items-center justify-center bg-black/40 p-4"
      role="presentation"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) {
          closeCreator();
        }
      }}
    >
      <div
        className="flex max-h-[calc(100vh-2rem)] w-full max-w-2xl flex-col overflow-hidden rounded-xl border bg-background shadow-2xl"
        role="dialog"
        aria-modal="true"
        aria-labelledby="page-creator-title"
      >
        <div className="border-b px-5 py-4">
          <div className="flex items-center justify-between gap-4">
            <div>
              <h2
                id="page-creator-title"
                className="text-lg font-semibold"
              >
                Tambah Page
              </h2>
              <p className="mt-1 text-sm text-muted-foreground">
                Pilih cara untuk memulai halaman baru.
              </p>
            </div>

            <button
              type="button"
              onClick={closeCreator}
              className="rounded-md px-2 py-1 text-lg text-muted-foreground hover:bg-muted"
              aria-label="Tutup"
            >
              ×
            </button>
          </div>
        </div>

        <div className="min-h-0 flex-1 overflow-y-auto p-5">
          {mode === null && (
            <div className="grid gap-4 sm:grid-cols-2">
              <button
                type="button"
                onClick={() => setMode("blank")}
                className="rounded-xl border p-5 text-left transition hover:border-primary hover:bg-muted/40"
              >
                <div className="mb-3 text-2xl">＋</div>
                <div className="font-semibold">Blank Page</div>
                <p className="mt-1 text-sm text-muted-foreground">
                  Mulai dari halaman kosong.
                </p>
              </button>

              <button
                type="button"
                onClick={() => setMode("template")}
                className="rounded-xl border p-5 text-left transition hover:border-primary hover:bg-muted/40"
              >
                <div className="mb-3 text-2xl">▦</div>
                <div className="font-semibold">From Template</div>
                <p className="mt-1 text-sm text-muted-foreground">
                  Gunakan struktur halaman yang sudah tersedia.
                </p>
              </button>
            </div>
          )}

          {mode !== null && (
            <div className="space-y-5">
              <button
                type="button"
                onClick={() => {
                  setMode(null);
                  setSelectedTemplateId(null);
                  setError(null);
                }}
                className="text-sm text-muted-foreground hover:text-foreground"
              >
                ← Kembali
              </button>

              {mode === "template" && (
                <div>
                  <div className="mb-3">
                    <h3 className="font-semibold">
                      Pilih Template
                    </h3>
                    <p className="text-sm text-muted-foreground">
                      Template hanya digunakan sebagai sumber awal.
                    </p>
                  </div>

                  <div className="space-y-3 rounded-lg border p-3">
                    <div className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">
                      System Templates
                    </div>

                    <div className="space-y-2">
                      {erpTemplates.map((template) => (
                      <button
                        key={template.id}
                        type="button"
                        onClick={() =>
                          setSelectedTemplateId(template.id)
                        }
                        className={[
                          "w-full rounded-lg border p-3.5 text-left transition hover:border-primary/60 hover:bg-muted/40 active:bg-muted/60",
                          selectedTemplateId === template.id
                            ? "border-primary bg-primary/5"
                            : "hover:bg-muted/40",
                        ].join(" ")}
                      >
                        <div className="flex items-center justify-between gap-3">
                          <div>
                            <div className="font-medium">
                              {template.name}
                            </div>
                            <div className="mt-0.5 text-xs text-muted-foreground">
                              <span className="mt-1 inline-flex rounded-full border px-2 py-0.5 text-[11px] font-medium text-muted-foreground">
                                {template.category}
                              </span>
                            </div>
                          </div>

                          {selectedTemplateId === template.id && (
                            <span className="text-xs font-medium">
                              Dipilih
                            </span>
                          )}
                        </div>

                        <p className="mt-2 text-sm text-muted-foreground">
                          {template.description}
                        </p>
                      </button>
                      ))}
                    </div>
                  </div>
                </div>
              )}

              <div className="grid gap-4 sm:grid-cols-2">
                <label className="space-y-1.5">
                  <span className="text-sm font-medium">
                    Nama Page *
                  </span>
                  <input
                    value={form.name}
                    onChange={(event) =>
                      updateName(event.target.value)
                    }
                    placeholder="Contoh: Sales Transaction"
                    className="h-10 w-full rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
                  />
                </label>

                <label className="space-y-1.5">
                  <span className="text-sm font-medium">
                    Slug
                  </span>
                  <input
                    value={form.slug}
                    onChange={(event) =>
                      setForm((current) => ({
                        ...current,
                        slug: event.target.value,
                      }))
                    }
                    placeholder="sales-transaction"
                    className="h-10 w-full rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
                  />
                </label>

                <label className="space-y-1.5">
                  <span className="text-sm font-medium">
                    Module
                  </span>
                  <input
                    value={form.module}
                    onChange={(event) =>
                      setForm((current) => ({
                        ...current,
                        module: event.target.value,
                      }))
                    }
                    placeholder="Sales"
                    className="h-10 w-full rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
                  />
                </label>

                <label className="space-y-1.5">
                  <span className="text-sm font-medium">
                    Icon
                  </span>
                  <input
                    value={form.icon}
                    onChange={(event) =>
                      setForm((current) => ({
                        ...current,
                        icon: event.target.value,
                      }))
                    }
                    placeholder="Receipt"
                    className="h-10 w-full rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
                  />
                </label>

                <label className="space-y-1.5 sm:col-span-2">
                  <span className="text-sm font-medium">
                    Status
                  </span>
                  <select
                    value={form.status}
                    onChange={(event) =>
                      setForm((current) => ({
                        ...current,
                        status: event.target.value,
                      }))
                    }
                    className="h-10 w-full rounded-md border bg-background px-3 text-sm outline-none focus:ring-2 focus:ring-primary/30"
                  >
                    <option value="active">Active</option>
                    <option value="inactive">Inactive</option>
                    <option value="draft">Draft</option>
                  </select>
                </label>
              </div>

              {mode === "template" && selectedTemplate && (
                <div className="rounded-lg border bg-muted/30 p-3 text-sm">
                  <span className="font-medium">
                    Template:
                  </span>{" "}
                  {selectedTemplate.name}
                  <span className="ml-2 text-muted-foreground">
                    ({selectedTemplate.components.length} root
                    components)
                  </span>
                </div>
              )}

              {error && (
                <div
                  role="alert"
                  className="rounded-md border border-destructive/30 bg-destructive/5 px-3 py-2 text-sm text-destructive"
                >
                  {error}
                </div>
              )}

              <div className="sticky bottom-0 -mx-1 flex justify-end gap-2 border-t bg-background/95 pt-4 backdrop-blur supports-[backdrop-filter]:bg-background/80">
                <button
                  type="button"
                  onClick={closeCreator}
                  className="rounded-md border px-4 py-2 text-sm font-medium hover:bg-muted"
                >
                  Batal
                </button>

                <button
                  type="button"
                  onClick={createPage}
                  className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground hover:bg-primary/90"
                >
                  Create Page
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
