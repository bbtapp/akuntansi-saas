import type { BarcodeInputProps } from "./BarcodeInput.types"

export function BarcodeInput({
    children,
    ...props
}: BarcodeInputProps){

    return (
        <div data-erp-component="BarcodeInput" {...props}>
            {children}
        </div>
    )

}
