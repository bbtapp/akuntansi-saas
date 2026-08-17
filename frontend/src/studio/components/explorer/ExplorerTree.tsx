import { useExplorer } from "../../hooks";

import { ExplorerItem } from "./ExplorerItem";

export function ExplorerTree() {

  const { tree } = useExplorer();

  return (

    <div className="space-y-1">

      {

        tree.map(node => (

          <ExplorerItem

            key={node.id}

            node={node}

            depth={0}

          />

        ))

      }

    </div>

  );

}
