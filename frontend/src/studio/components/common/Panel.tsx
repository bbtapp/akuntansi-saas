import type { HTMLAttributes } from "react";

interface PanelProps extends HTMLAttributes<HTMLDivElement> {
  title?: string;
}

export function Panel({
  title,
  children,
  className = "",
  ...props
}: PanelProps) {
  return (
    <section
      className={[
        "flex h-full min-h-0 min-w-0 flex-col",
        "overflow-hidden bg-background",
        className,
      ].join(" ")}
      {...props}
    >
      {title && (
        <header className="flex h-11 shrink-0 items-center border-b px-4 text-sm font-semibold">
          {title}
        </header>
      )}

      <div className="min-h-0 min-w-0 flex-1">
        {children}
      </div>
    </section>
  );
}
