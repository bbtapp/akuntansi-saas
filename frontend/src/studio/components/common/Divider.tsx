interface DividerProps {
  vertical?: boolean;
}

export function Divider({
  vertical = false,
}: DividerProps) {

  return vertical ? (
    <div className="h-full w-px bg-border" />
  ) : (
    <div className="h-px w-full bg-border" />
  );

}
