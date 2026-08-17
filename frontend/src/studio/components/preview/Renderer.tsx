import { usePreview } from "../../hooks";
import { RenderNode } from "./RenderNode";

interface Props {
  dropTargetId?: string | null;
  dropBefore?: boolean;
  dropPosition?: "top" | "bottom" | "left" | "right" | "inside" | null;
}

export function Renderer({
  dropTargetId = null,
  dropBefore = true,
  dropPosition = null,
}: Props) {
  const { components } = usePreview();

  if (components.length === 0) {
    return (
      <div className="flex min-h-[500px] items-center justify-center p-10 text-sm text-muted-foreground">
        Belum ada component.
      </div>
    );
  }

  return (
    <div className="min-h-full">
      {components.map((node) => (
        <RenderNode
          key={node.id}
          node={node}
          dropTargetId={dropTargetId}
          dropBefore={dropBefore}
          dropPosition={dropPosition}
        />
      ))}
    </div>
  );
}
