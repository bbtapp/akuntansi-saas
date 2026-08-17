export type InventoryTransactionType =
    | "IN"
    | "OUT"

export interface InventoryTransaction{

    id:string

    itemId:string

    type:InventoryTransactionType

    quantity:number

    date:Date

    note?:string

}
