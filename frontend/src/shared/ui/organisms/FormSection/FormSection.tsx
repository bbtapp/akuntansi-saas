import type {
    FormSectionProps
} from "./FormSection.types"

export function FormSection({
    children,
    ...props
}: FormSectionProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
