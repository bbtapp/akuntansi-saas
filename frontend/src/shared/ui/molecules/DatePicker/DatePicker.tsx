import type {
    DatePickerProps
} from "./DatePicker.types"

export function DatePicker({

    children,

    ...props

}: DatePickerProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
