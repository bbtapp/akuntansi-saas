import type {
    AuthLayoutProps
} from "./AuthLayout.types"

export function AuthLayout({

    children,

    ...props

}: AuthLayoutProps) {

    return (

        <div {...props}>

            {children}

        </div>

    )

}
