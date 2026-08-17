import type { PercentageInputProps } from "./PercentageInput.types"

export function PercentageInput({
    children,
    ...props
}: PercentageInputProps){

    return (
        <div data-erp-component="PercentageInput" {...props}>
            {children}
        </div>
    )

}
