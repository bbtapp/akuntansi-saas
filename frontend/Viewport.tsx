import { Canvas } from "./Canvas";

export function Viewport() {
  return (
    <div
      className={[
        "relative h-full min-h-0 w-full",
        "overflow-auto",
        "bg-muted/50",
      ].join(" ")}
    >
      <div className="min-h-full min-w-full p-6">
        <Canvas />
      </div>
    </div>
  );
}
