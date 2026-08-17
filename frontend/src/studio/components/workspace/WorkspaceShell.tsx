import type { PropsWithChildren } from "react";

import { useWorkspace } from "../../hooks";

export function WorkspaceShell({
  children,
}: PropsWithChildren) {

  const {
    workspace,
    activeTab,
  } = useWorkspace();

  return (

    <section className="flex h-full flex-col">

      <header className="border-b px-4 py-2">

        <h2 className="text-sm font-semibold">
          {workspace?.name ?? "Workspace"}
        </h2>

      </header>

      <main className="flex-1 overflow-hidden">

        {children}

      </main>

      <footer className="border-t px-4 py-1 text-xs text-muted-foreground">

        {activeTab
          ? activeTab.title
          : "No tab opened"}

      </footer>

    </section>

  );

}
