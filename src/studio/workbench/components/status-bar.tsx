import type { ReactNode } from "react";

export interface StatusBarItem {

  id: string;

  content: ReactNode;

}

export interface StatusBarProps {

  items?: readonly StatusBarItem[];

}

export function StatusBar({

  items = [],

}: StatusBarProps) {

  return (

    <footer
      className="
        flex
        h-8
        items-center
        justify-between
        border-t
        bg-background
        px-3
        text-xs
      "
    >

      <div className="flex items-center gap-3">

        {items.map((item) => (

          <div key={item.id}>

            {item.content}

          </div>

        ))}

      </div>

    </footer>

  );

}
