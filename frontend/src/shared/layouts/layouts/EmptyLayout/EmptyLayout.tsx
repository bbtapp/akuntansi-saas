import type {
    EmptyLayoutProps
} from "./EmptyLayout.types"

export function EmptyLayout({

    children,

    ...props

}: EmptyLayoutProps) {

    return (

        <div {...props}>

            {children}

        </div>

    )

}
