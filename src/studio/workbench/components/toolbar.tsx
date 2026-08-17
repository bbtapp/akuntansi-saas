import type { ReactNode } from "react";

export interface ToolbarItem {

  id: string;

  label: string;

  icon?: ReactNode;

  disabled?: boolean;

  onClick?: () => void;

}

export interface ToolbarProps {

  items?: readonly ToolbarItem[];

}

export function Toolbar({

  items = [],

}: ToolbarProps) {

  return (

    <header
      className="
        flex
        h-10
        items-center
        gap-2
        border-b
        bg-background
        px-2
      "
    >

      {items.map((item) => (

        <button
          key={item.id}
          type="button"
          disabled={item.disabled}
          onClick={item.onClick}
          className="
            inline-flex
            items-center
            gap-2
            rounded-md
            px-2
            py-1
            text-sm
            hover:bg-accent
            disabled:pointer-events-none
            disabled:opacity-50
          "
        >
          {item.icon}
          <span>{item.label}</span>
        </button>

      ))}

    </header>

  );

}
