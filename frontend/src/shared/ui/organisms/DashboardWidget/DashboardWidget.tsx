import type {
    DashboardWidgetProps
} from "./DashboardWidget.types"

export function DashboardWidget({
    children,
    ...props
}: DashboardWidgetProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
