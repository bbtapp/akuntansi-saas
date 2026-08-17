import type {
    ThemeSwitcherProps
} from "./ThemeSwitcher.types"

export function ThemeSwitcher({

    children,

    ...props

}: ThemeSwitcherProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
