import type {
    TestPageProps
} from "./TestPage.types"

export function TestPage({
    children,
    ...props
}: TestPageProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
