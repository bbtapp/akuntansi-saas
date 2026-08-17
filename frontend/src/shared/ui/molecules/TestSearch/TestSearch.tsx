import type {
    TestSearchProps
} from "./TestSearch.types"

export function TestSearch({

    children,

    ...props

}: TestSearchProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
