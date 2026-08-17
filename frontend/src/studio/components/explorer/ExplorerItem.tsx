import type { ExplorerNode } from "../../types";

import { ExplorerNode as Node } from "./ExplorerNode";

interface Props {

  node: ExplorerNode;

  depth: number;

}

export function ExplorerItem({

  node,

  depth,

}: Props) {

  return (

    <>

      <Node

        node={node}

        depth={depth}

      />

      {

        node.children?.map(child => (

          <ExplorerItem

            key={child.id}

            node={child}

            depth={depth + 1}

          />

        ))

      }

    </>

  );

}
