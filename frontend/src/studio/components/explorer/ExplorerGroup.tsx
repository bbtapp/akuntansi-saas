import type { ReactNode } from "react"

interface Props {

    title: string

    children: ReactNode

}

export function ExplorerGroup({

    title,

    children

}: Props) {

    return (

        <div className="space-y-2">

            <div
                className="px-3 text-xs font-semibold uppercase tracking-wide text-muted-foreground"
            >

                {title}

            </div>

            <div>

                {children}

            </div>

        </div>

    )

}
