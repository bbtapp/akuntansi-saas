import type { TaxInputProps } from "./TaxInput.types"

export function TaxInput({
    children,
    ...props
}: TaxInputProps){

    return (
        <div data-erp-component="TaxInput" {...props}>
            {children}
        </div>
    )

}
