import { Panel } from "../common";

import { ExplorerSearch } from "./ExplorerSearch";
import { ExplorerTree } from "./ExplorerTree";

export function Explorer() {

  return (

    <Panel title="Explorer">

      <ExplorerSearch />

      <ExplorerTree />

    </Panel>

  );

}
