import type {
    SearchInputProps
} from "./SearchInput.types"

export function SearchInput({

    children,

    ...props

}: SearchInputProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
