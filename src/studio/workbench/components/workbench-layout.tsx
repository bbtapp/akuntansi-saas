import type {
  ReactNode,
} from "react";

export interface WorkbenchLayoutProps {

  header?: ReactNode;

  toolbar?: ReactNode;

  sidebar?: ReactNode;

  workspace: ReactNode;

  statusBar?: ReactNode;

  overlay?: ReactNode;

}

export function WorkbenchLayout({

  header,

  toolbar,

  sidebar,

  workspace,

  statusBar,

  overlay,

}: WorkbenchLayoutProps) {

  return (

    <div className="flex h-screen flex-col">

      {header}

      {toolbar}

      <div className="flex flex-1 overflow-hidden">

        {sidebar}

        <main className="flex-1 overflow-hidden">

          {workspace}

        </main>

      </div>

      {statusBar}

      {overlay}

    </div>

  );

}
