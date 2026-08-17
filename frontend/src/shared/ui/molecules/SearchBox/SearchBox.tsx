import type {
    SearchBoxProps
} from "./SearchBox.types"

export function SearchBox({

    children,

    ...props

}: SearchBoxProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
