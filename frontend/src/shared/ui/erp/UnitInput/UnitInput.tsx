import type { UnitInputProps } from "./UnitInput.types"

export function UnitInput({
    children,
    ...props
}: UnitInputProps){

    return (
        <div data-erp-component="UnitInput" {...props}>
            {children}
        </div>
    )

}
