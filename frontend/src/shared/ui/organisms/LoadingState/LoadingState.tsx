import type {
    LoadingStateProps
} from "./LoadingState.types"

export function LoadingState({
    children,
    ...props
}: LoadingStateProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
