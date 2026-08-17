import type {
    ErrorStateProps
} from "./ErrorState.types"

export function ErrorState({
    children,
    ...props
}: ErrorStateProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
