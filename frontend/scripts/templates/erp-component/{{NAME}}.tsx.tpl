import type { {{NAME}}Props } from "./{{NAME}}.types"

export function {{NAME}}({
    children,
    ...props
}: {{NAME}}Props){

    return (
        <div data-erp-component="{{NAME}}" {...props}>
            {children}
        </div>
    )

}
