import type { InventoryTransaction } from "./transaction.types"

import { findItem } from "./item.service"

const transactions:InventoryTransaction[]=[]

export function getTransactions(){

    return transactions

}

export function addTransaction(

    transaction:InventoryTransaction

){

    const item = findItem(transaction.itemId)

    if(!item){

        throw new Error("Item not found")

    }

    if(transaction.type==="IN"){

        item.stock += transaction.quantity

    }else{

        if(item.stock < transaction.quantity){

            throw new Error("Insufficient stock")

        }

        item.stock -= transaction.quantity

    }

    transactions.push(transaction)

}
