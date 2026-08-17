import type {
    FooterProps
} from "./Footer.types"

export function Footer({
    children,
    ...props
}: FooterProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
