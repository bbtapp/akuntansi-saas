import type { PreviewRendererProps } from "../preview/registry/component-registry";

import { RenderNode } from "../preview/RenderNode";

export function SectionRenderer({
  node,
  dropTargetId,
  dropBefore,
  dropPosition,
}: PreviewRendererProps) {
  const columns = Math.max(
    1,
    Math.min(
      3,
      Number(node.props.columns ?? 1),
    ),
  );

  const gap = Number(
    node.props.gap ?? 16,
  );

  const padding = Number(
    node.props.padding ?? 16,
  );

  return (
    <section
      className="w-full rounded-xl border border-border/70 bg-background/80"
      style={{
        display: "grid",
        gridTemplateColumns:
          `repeat(${columns}, minmax(0, 1fr))`,
        gap: `${gap}px`,
        padding: `${padding}px`,
      }}
    >
      {(node.children ?? []).map(
        (column) => (
          <RenderNode
            key={column.id}
            node={column}
            dropTargetId={dropTargetId}
            dropBefore={dropBefore}
            dropPosition={dropPosition}
          />
        ),
      )}
    </section>
  );
}

export function ColumnRenderer({
  node,
  dropTargetId,
  dropBefore,
  dropPosition,
}: PreviewRendererProps) {
  const children =
    node.children ?? [];

  const isRowGroup =
    node.props.__layoutGroup === true;

  return (
    <div
      className={
        isRowGroup
          ? "min-w-0"
          : [
              "min-w-0 min-h-[90px]",
              "rounded-lg border border-dashed",
              "border-border/70",
              "bg-muted/20",
              "p-2",
              "transition-all duration-150",
              "hover:border-primary/50 hover:bg-primary/[0.03]",
            ].join(" ")
      }
    >
      {children.length === 0 ? (
        <div className="flex min-h-[70px] items-center justify-center text-[10px] text-muted-foreground">
          Lepaskan component di sini
        </div>
      ) : (
        <div
          className={[
            "flex min-w-0",
            node.props.layoutDirection === "row"
              ? "flex-row flex-wrap items-start"
              : "flex-col",
            "gap-2",
          ].join(" ")}
        >
          {children.map((child) => (
            <div
              key={child.id}
              className={
                node.props.layoutDirection === "row"
                  ? "min-w-0 shrink-0"
                  : "min-w-0"
              }
            >
              <RenderNode
                node={child}
                dropTargetId={dropTargetId}
                dropBefore={dropBefore}
                dropPosition={dropPosition}
              />
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
