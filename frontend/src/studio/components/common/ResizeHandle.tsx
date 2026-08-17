interface ResizeHandleProps {
  vertical?: boolean;
}

export function ResizeHandle({
  vertical = true,
}: ResizeHandleProps) {

  return (
    <div
      className={
        vertical
          ? "w-1 cursor-col-resize bg-border hover:bg-primary/40"
          : "h-1 cursor-row-resize bg-border hover:bg-primary/40"
      }
    />
  );

}
