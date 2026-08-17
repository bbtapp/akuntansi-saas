import type {
    SearchSelectProps
} from "./SearchSelect.types"

export function SearchSelect({

    children,

    ...props

}: SearchSelectProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
