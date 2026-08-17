
import type { PreviewComponent } from "../types";

export type PreviewDropPosition =
  | "left"
  | "right"
  | "top"
  | "bottom"
  | "inside";

export interface PreviewDropLocation {
  parentId: string | null;
  insertBeforeId: string | null;
  position: PreviewDropPosition;
  targetId: string | null;
  targetType: string | null;
}

export function findParent(
  nodes: PreviewComponent[],
  targetId: string,
): PreviewComponent | null {
  for (const node of nodes) {
    if (node.children?.some((child) => child.id === targetId)) {
      return node;
    }

    const found = findParent(node.children ?? [], targetId);

    if (found) {
      return found;
    }
  }

  return null;
}

export function findNextSibling(
  nodes: PreviewComponent[],
  targetId: string,
): PreviewComponent | null {
  for (let index = 0; index < nodes.length; index += 1) {
    if (nodes[index].id === targetId) {
      return nodes[index + 1] ?? null;
    }

    const nested = findNextSibling(
      nodes[index].children ?? [],
      targetId,
    );

    if (nested) {
      return nested;
    }
  }

  return null;
}

function findPreviewNode(
  nodes: PreviewComponent[],
  id: string,
): PreviewComponent | null {
  for (const node of nodes) {
    if (node.id === id) {
      return node;
    }

    const found = findPreviewNode(
      node.children ?? [],
      id,
    );

    if (found) {
      return found;
    }
  }

  return null;
}

export function resolveDropLocation(
  nodes: PreviewComponent[],
  targetId: string | null,
  position: PreviewDropPosition,
): PreviewDropLocation {
  const empty = {
    parentId: null,
    insertBeforeId: null,
    position,
    targetId: null,
    targetType: null,
  };

  if (!targetId) {
    return empty;
  }

  const target = findPreviewNode(
    nodes,
    targetId,
  );

  if (!target) {
    return empty;
  }

  /*
   * Section is a layout container.
   * "inside" means the first Column.
   */
  if (
    target.type === "Section" &&
    position === "inside"
  ) {
    const firstColumn =
      (target.children ?? []).find(
        (child) => child.type === "Column",
      );

    if (firstColumn) {
      return {
        parentId: firstColumn.id,
        insertBeforeId: null,
        position: "inside",
        targetId: target.id,
        targetType: target.type,
      };
    }
  }

  /*
   * Column is the component container.
   */
  if (
    target.type === "Column" &&
    position === "inside"
  ) {
    return {
      parentId: target.id,
      insertBeforeId: null,
      position,
      targetId: target.id,
      targetType: target.type,
    };
  }

  const parent = findParent(
    nodes,
    targetId,
  );

  const siblings =
    parent?.children ?? nodes;

  const index = siblings.findIndex(
    (node) => node.id === targetId,
  );

  if (index < 0) {
    return empty;
  }

  if (
    position === "top" ||
    position === "left"
  ) {
    return {
      parentId: parent?.id ?? null,
      insertBeforeId: target.id,
      position,
      targetId: target.id,
      targetType: target.type,
    };
  }

  const next = siblings[index + 1];

  return {
    parentId: parent?.id ?? null,
    insertBeforeId: next?.id ?? null,
    position,
    targetId: target.id,
    targetType: target.type,
  };
}

export function movePreviewComponentToLocation(
  nodes: PreviewComponent[],
  id: string,
  location: PreviewDropLocation,
): PreviewComponent[] {
  const source = findPreviewNode(
    nodes,
    id,
  );

  if (!source) {
    return nodes;
  }

  if (
    location.targetId === id ||
    location.parentId === id
  ) {
    return nodes;
  }

  /*
   * Do not allow a component to be moved
   * into its own descendant.
   */
  if (
    location.targetId &&
    sourceContainsId(
      source,
      location.targetId,
    )
  ) {
    return nodes;
  }

  const withoutSource =
    removePreviewComponent(
      nodes,
      id,
    );

  const targetId =
    location.targetId;

  if (
    targetId &&
    !findPreviewNode(
      withoutSource,
      targetId,
    )
  ) {
    return nodes;
  }

  let parentId =
    location.parentId;

  let insertBeforeId =
    location.insertBeforeId;

  if (
    location.position === "left" ||
    location.position === "right"
  ) {
    if (!targetId) {
      return nodes;
    }

    return moveIntoLocalRowGroup(
      withoutSource,
      source,
      targetId,
      location.position,
    );
  }

  if (
    location.position === "inside"
  ) {
    const target =
      targetId
        ? findPreviewNode(
            withoutSource,
            targetId,
          )
        : null;

    if (
      target?.type === "Column"
    ) {
      parentId = target.id;
      insertBeforeId = null;
    }
  }

  if (
    location.position === "top"
  ) {
    const topTarget =
      targetId
        ? findPreviewNode(
            withoutSource,
            targetId,
          )
        : null;

    const targetParent =
      topTarget
        ? findParent(
            withoutSource,
            topTarget.id,
          )
        : null;

    if (
      targetParent?.type === "Column" &&
      targetParent.props.__layoutGroup === true
    ) {
      const groupParent =
        findParent(
          withoutSource,
          targetParent.id,
        );

      const siblings =
        groupParent?.children ??
        withoutSource;

      const groupIndex =
        siblings.findIndex(
          (item) =>
            item.id === targetParent.id,
        );

      return insertPreviewComponent(
        withoutSource,
        source,
        groupParent?.id ?? null,
        groupIndex >= 0
          ? targetParent.id
          : null,
      );
    }
    const target =
      targetId
        ? findPreviewNode(
            withoutSource,
            targetId,
          )
        : null;

    if (target) {
      const parent =
        findParent(
          withoutSource,
          target.id,
        );

      parentId =
        parent?.id ?? null;

      insertBeforeId =
        target.id;
    }
  }

  if (
    location.position === "bottom"
  ) {
    const target =
      targetId
        ? findPreviewNode(
            withoutSource,
            targetId,
          )
        : null;

    if (target) {
      const parent =
        findParent(
          withoutSource,
          target.id,
        );

      const siblings =
        parent?.children ??
        withoutSource;

      const index =
        siblings.findIndex(
          (item) =>
            item.id === target.id,
        );

      parentId =
        parent?.id ?? null;

      insertBeforeId =
        index >= 0
          ? siblings[index + 1]?.id ??
            null
          : null;
    }
  }

  return insertPreviewComponent(
    withoutSource,
    source,
    parentId,
    insertBeforeId,
  );
}

function createRowGroup(
  first: PreviewComponent,
  second: PreviewComponent,
): PreviewComponent {
  return {
    id: `layout-row-${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 8)}`,
    type: "Column",
    props: {
      layoutDirection: "row",
      __layoutGroup: true,
    },
    children: [
      first,
      second,
    ],
  };
}

function replacePreviewNode(
  nodes: PreviewComponent[],
  targetId: string,
  replacement: PreviewComponent,
): PreviewComponent[] {
  return nodes.map((node) => {
    if (node.id === targetId) {
      return replacement;
    }

    return {
      ...node,
      children: replacePreviewNode(
        node.children ?? [],
        targetId,
        replacement,
      ),
    };
  });
}

function moveIntoLocalRowGroup(
  nodes: PreviewComponent[],
  source: PreviewComponent,
  targetId: string,
  position: "left" | "right",
): PreviewComponent[] {
  const target = findPreviewNode(nodes, targetId);

  if (!target) {
    return nodes;
  }

  const parent = findParent(nodes, targetId);

  if (
    parent?.type === "Column" &&
    parent.props.__layoutGroup === true
  ) {
    const children = [
      ...(parent.children ?? []),
    ];

    const index = children.findIndex(
      (child) => child.id === targetId,
    );

    if (index < 0) {
      return nodes;
    }

    children.splice(
      position === "left"
        ? index
        : index + 1,
      0,
      source,
    );

    return updatePreviewComponent(
      nodes,
      parent.id,
      (node) => ({
        ...node,
        children,
      }),
    );
  }

  const group =
    position === "left"
      ? createRowGroup(source, target)
      : createRowGroup(target, source);

  return replacePreviewNode(
    nodes,
    targetId,
    group,
  );
}

export function insertPreviewComponentToLocation(
  nodes: PreviewComponent[],
  node: PreviewComponent,
  location: PreviewDropLocation,
): PreviewComponent[] {
  if (
    location.position === "left" ||
    location.position === "right"
  ) {
    if (!location.targetId) {
      return nodes;
    }

    return moveIntoLocalRowGroup(
      nodes,
      node,
      location.targetId,
      location.position,
    );
  }

  let parentId = location.parentId;
  let insertBeforeId = location.insertBeforeId;

  if (location.position === "inside") {
    const target = location.targetId
      ? findPreviewNode(nodes, location.targetId)
      : null;

    if (target?.type === "Column") {
      parentId = target.id;
      insertBeforeId = null;
    }
  }

  return insertPreviewComponent(
    nodes,
    node,
    parentId,
    insertBeforeId,
  );
}

function sourceContainsId(
  source: PreviewComponent,
  id: string,
): boolean {
  return (
    source.id === id ||
    (source.children ?? []).some(
      (child) =>
        sourceContainsId(
          child,
          id,
        ),
    )
  );
}


export function insertPreviewComponent(
  nodes: PreviewComponent[],
  node: PreviewComponent,
  parentId: string | null,
  insertBeforeId: string | null,
): PreviewComponent[] {
  if (parentId === null) {
    const result = [...nodes];

    if (insertBeforeId) {
      const index = result.findIndex(
        (item) => item.id === insertBeforeId,
      );

      if (index >= 0) {
        result.splice(index, 0, node);
        return result;
      }
    }

    result.push(node);
    return result;
  }

  return nodes.map((item) => {
    if (item.id === parentId) {
      const children = [...(item.children ?? [])];

      if (insertBeforeId) {
        const index = children.findIndex(
          (child) => child.id === insertBeforeId,
        );

        if (index >= 0) {
          children.splice(index, 0, node);
        } else {
          children.push(node);
        }
      } else {
        children.push(node);
      }

      return {
        ...item,
        children,
      };
    }

    return {
      ...item,
      children: insertPreviewComponent(
        item.children ?? [],
        node,
        parentId,
        insertBeforeId,
      ),
    };
  });
}


export function updatePreviewComponent(
  nodes: PreviewComponent[],
  id: string,
  updater: (
    node: PreviewComponent,
  ) => PreviewComponent,
): PreviewComponent[] {
  return nodes.map((node) => {
    if (node.id === id) {
      return updater(node);
    }

    return {
      ...node,
      children: updatePreviewComponent(
        node.children ?? [],
        id,
        updater,
      ),
    };
  });
}

export function removePreviewComponent(
  nodes: PreviewComponent[],
  id: string,
): PreviewComponent[] {
  const result: PreviewComponent[] = [];

  for (const node of nodes) {
    if (node.id === id) {
      continue;
    }

    result.push({
      ...node,
      children: removePreviewComponent(
        node.children ?? [],
        id,
      ),
    });
  }

  return result;
}

export function duplicatePreviewComponent(
  nodes: PreviewComponent[],
  id: string,
): {
  nodes: PreviewComponent[];
  duplicatedId: string | null;
} {
  let duplicatedId: string | null = null;

  function createNewId(
    source: PreviewComponent,
  ): string {
    return `${source.type.toLowerCase()}-${Date.now()}-${Math.random()
      .toString(36)
      .slice(2, 9)}`;
  }

  function cloneWithNewIds(
    source: PreviewComponent,
    isRoot: boolean,
  ): PreviewComponent {
    const newId = createNewId(source);

    if (isRoot) {
      duplicatedId = newId;
    }

    return {
      ...structuredClone(source),
      id: newId,
      children: (source.children ?? []).map(
        (child) =>
          cloneWithNewIds(child, false),
      ),
    };
  }

  function walk(
    source: PreviewComponent[],
  ): PreviewComponent[] {
    const result: PreviewComponent[] = [];

    for (const node of source) {
      result.push(node);

      if (node.id === id) {
        result.push(
          cloneWithNewIds(node, true),
        );
        continue;
      }

      const children = walk(
        node.children ?? [],
      );

      result[result.length - 1] =
        children === node.children
          ? node
          : {
              ...node,
              children,
            };
    }

    return result;
  }

  return {
    nodes: walk(nodes),
    duplicatedId,
  };
}


export function movePreviewComponent(
  nodes: PreviewComponent[],
  id: string,
  direction: "up" | "down",
): PreviewComponent[] {
  function move(
    source: PreviewComponent[],
  ): PreviewComponent[] {
    const result = source.map((node) => ({
      ...node,
      children: move(node.children ?? []),
    }));

    const index = result.findIndex(
      (node) => node.id === id,
    );

    if (index >= 0) {
      const target =
        direction === "up"
          ? index - 1
          : index + 1;

      if (
        target >= 0 &&
        target < result.length
      ) {
        const current = result[index];
        result[index] = result[target];
        result[target] = current;
      }

      return result;
    }

    return result;
  }

  return move(nodes);
}
