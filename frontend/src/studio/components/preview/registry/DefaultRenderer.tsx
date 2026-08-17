import type { PreviewRendererProps } from "./component-registry";

export function DefaultRenderer({
  node,
}: PreviewRendererProps) {

  return (
    <div className="rounded border border-dashed p-3 text-sm">
      Unknown component: {node.type}
    </div>
  );

}
