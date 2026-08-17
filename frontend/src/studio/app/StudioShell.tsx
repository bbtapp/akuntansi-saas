import type { ReactNode } from "react";

interface Props {
  children: ReactNode;
}

export function StudioShell({ children }: Props) {
  return (
    <div className="flex h-screen w-screen overflow-hidden bg-background text-foreground">
      {children}
    </div>
  );
}
