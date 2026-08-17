import { Canvas } from "./Canvas";

export function Viewport() {
  return (
    <div className="h-full min-h-0 min-w-0 overflow-auto bg-muted/40 p-6">
      <div className="flex min-h-full min-w-full items-start justify-center">
        <Canvas />
      </div>
    </div>
  );
}
