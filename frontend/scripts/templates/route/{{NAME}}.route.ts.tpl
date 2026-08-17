import { createFileRoute } from "@tanstack/react-router"

export const Route =
    createFileRoute("/{{name}}")({

        component: {{NAME}}Page

    })

function {{NAME}}Page(){

    return (

        <div>

            {{NAME}} Page

        </div>

    )

}
