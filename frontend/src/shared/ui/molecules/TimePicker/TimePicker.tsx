import type {
    TimePickerProps
} from "./TimePicker.types"

export function TimePicker({

    children,

    ...props

}: TimePickerProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
