import type {
    DateRangePickerProps
} from "./DateRangePicker.types"

export function DateRangePicker({

    children,

    ...props

}: DateRangePickerProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
