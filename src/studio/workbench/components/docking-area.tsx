import type { ReactNode } from "react";

export interface DockingAreaProps {

  children: ReactNode;

}

export function DockingArea({

  children,

}: DockingAreaProps) {

  return (

    <section
      className="
        flex
        flex-1
        overflow-hidden
        bg-background
      "
    >

      {children}

    </section>

  );

}
