import type { WeightInputProps } from "./WeightInput.types"

export function WeightInput({
    children,
    ...props
}: WeightInputProps){

    return (
        <div data-erp-component="WeightInput" {...props}>
            {children}
        </div>
    )

}
