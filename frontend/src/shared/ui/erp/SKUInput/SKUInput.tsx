import type { SKUInputProps } from "./SKUInput.types"

export function SKUInput({
    children,
    ...props
}: SKUInputProps){

    return (
        <div data-erp-component="SKUInput" {...props}>
            {children}
        </div>
    )

}
