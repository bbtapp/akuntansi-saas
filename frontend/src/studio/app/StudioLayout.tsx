import type { ReactNode } from "react";

interface StudioLayoutProps {
  toolbar: ReactNode;
  explorer: ReactNode;
  preview: ReactNode;
  inspector: ReactNode;
  previewFocus?: boolean;
}

export function StudioLayout({
  toolbar,
  explorer,
  preview,
  inspector,
  previewFocus = false,
}: StudioLayoutProps) {
  if (previewFocus) {
    return (
      <div className="flex h-full min-h-0 min-w-0 flex-col overflow-hidden">
        <main className="min-h-0 min-w-0 flex-1 overflow-hidden">
          {preview}
        </main>
      </div>
    );
  }

  return (
    <div className="flex h-full min-h-0 min-w-0 flex-col overflow-hidden">
      <header className="shrink-0">
        {toolbar}
      </header>

      <main
        className="
          grid
          min-h-0
          min-w-0
          flex-1
          overflow-hidden
          grid-cols-[220px_minmax(0,1fr)_260px]
        "
      >
        <aside
          className="
            min-h-0
            min-w-0
            overflow-hidden
            border-r
            bg-background
          "
        >
          {explorer}
        </aside>

        <section
          className="
            min-h-0
            min-w-0
            overflow-hidden
            bg-muted/20
          "
        >
          {preview}
        </section>

        <aside
          className="
            min-h-0
            min-w-0
            overflow-hidden
            border-l
            bg-background
          "
        >
          {inspector}
        </aside>
      </main>
    </div>
  );
}
