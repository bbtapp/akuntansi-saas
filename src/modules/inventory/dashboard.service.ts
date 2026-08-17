import { getItems } from "./item.service"
import { getTransactions } from "./transaction.service"

export interface InventoryDashboard{

    totalItems:number

    totalStock:number

    totalTransactions:number

}

export function getInventoryDashboard():InventoryDashboard{

    const items = getItems()

    const transactions = getTransactions()

    const totalStock = items.reduce(

        (sum,item)=>sum + item.stock,

        0

    )

    return{

        totalItems:items.length,

        totalStock,

        totalTransactions:transactions.length

    }

}
