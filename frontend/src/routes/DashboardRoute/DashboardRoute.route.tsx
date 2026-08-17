import { createFileRoute } from "@tanstack/react-router"

export const Route =
    createFileRoute("/DashboardRoute/DashboardRoute")({

        component: DashboardRoutePage

    })

function DashboardRoutePage(){

    return (

        <div>

            DashboardRoute Page

        </div>

    )

}
