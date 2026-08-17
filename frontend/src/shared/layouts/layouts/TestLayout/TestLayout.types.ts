import type {
    HTMLAttributes,
    ReactNode
} from "react"

export interface TestLayoutProps
extends HTMLAttributes<HTMLDivElement> {

    children?: ReactNode

}
