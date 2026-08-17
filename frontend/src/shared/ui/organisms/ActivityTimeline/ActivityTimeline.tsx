import type {
    ActivityTimelineProps
} from "./ActivityTimeline.types"

export function ActivityTimeline({
    children,
    ...props
}: ActivityTimelineProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
