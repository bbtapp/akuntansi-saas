import type {
    WorkspaceSwitcherProps
} from "./WorkspaceSwitcher.types"

export function WorkspaceSwitcher({

    children,

    ...props

}: WorkspaceSwitcherProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
