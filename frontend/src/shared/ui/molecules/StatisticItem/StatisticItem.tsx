import type {
    StatisticItemProps
} from "./StatisticItem.types"

export function StatisticItem({

    children,

    ...props

}: StatisticItemProps){

    return (

        <div {...props}>

            {children}

        </div>

    )

}
