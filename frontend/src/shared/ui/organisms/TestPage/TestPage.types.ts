import type {
    HTMLAttributes,
    ReactNode
} from "react"

export interface TestPageProps
extends HTMLAttributes<HTMLElement>{

    children?: ReactNode

}
