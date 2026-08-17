import type {
    DashboardLayoutProps
} from "./DashboardLayout.types"

export function DashboardLayout({

    children,

    ...props

}: DashboardLayoutProps) {

    return (

        <div {...props}>

            {children}

        </div>

    )

}
