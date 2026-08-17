import type { ReactNode } from "react";

interface ScrollAreaProps {
  children: ReactNode;
}

export function ScrollArea({
  children,
}: ScrollAreaProps) {

  return (
    <div className="h-full overflow-auto">
      {children}
    </div>
  );

}
