import type {
    TestLayoutProps
} from "./TestLayout.types"

export function TestLayout({

    children,

    ...props

}: TestLayoutProps) {

    return (

        <div {...props}>

            {children}

        </div>

    )

}
