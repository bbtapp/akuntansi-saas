import type {
    DateTimePickerProps
} from "./DateTimePicker.types"

export function DateTimePicker({

    children,

    ...props

}: DateTimePickerProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
