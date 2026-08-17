import type {
    {{NAME}}Props
} from "./{{NAME}}.types"

export function {{NAME}}({
    children,
    ...props
}: {{NAME}}Props){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
