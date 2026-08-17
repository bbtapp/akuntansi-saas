import type { ReactNode } from "react";

import { WorkbenchLayout } from "./workbench-layout";
import { Toolbar } from "./toolbar";
import { StatusBar } from "./status-bar";
import { DockingArea } from "./docking-area";

export interface WorkbenchHostProps {

  workspace: ReactNode;

  sidebar?: ReactNode;

  header?: ReactNode;

  overlay?: ReactNode;

}

export function WorkbenchHost({

  workspace,

  sidebar,

  header,

  overlay,

}: WorkbenchHostProps) {

  return (

    <WorkbenchLayout

      header={header}

      toolbar={
        <Toolbar />
      }

      sidebar={sidebar}

      workspace={
        <DockingArea>
          {workspace}
        </DockingArea>
      }

      statusBar={
        <StatusBar />
      }

      overlay={overlay}

    />

  );

}
