import type {
    NotificationPanelProps
} from "./NotificationPanel.types"

export function NotificationPanel({
    children,
    ...props
}: NotificationPanelProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
