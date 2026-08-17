import { Header } from "./header"
import { Sidebar } from "./sidebar"
import { Workspace } from "./workspace"

import { Outlet } from "react-router-dom"

export function AppShell() {

    return (

        <div className="flex h-screen">

            <Sidebar />

            <div className="flex flex-1 flex-col">

                <Header />

                <Workspace>

                    <Outlet />

                </Workspace>

            </div>

        </div>

    )

}
