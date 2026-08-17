import type {
    WorkspaceLayoutProps
} from "./WorkspaceLayout.types"

export function WorkspaceLayout({

    children,

    ...props

}: WorkspaceLayoutProps) {

    return (

        <div {...props}>

            {children}

        </div>

    )

}
