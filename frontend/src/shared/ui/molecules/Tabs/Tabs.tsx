import type {
    TabsProps
} from "./Tabs.types"

export function Tabs({

    children,

    ...props

}: TabsProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
