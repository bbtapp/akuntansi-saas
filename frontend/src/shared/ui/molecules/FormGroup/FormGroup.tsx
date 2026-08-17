import type {
    FormGroupProps
} from "./FormGroup.types"

export function FormGroup({

    children,

    ...props

}: FormGroupProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
