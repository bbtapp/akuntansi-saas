import type { InventoryItem } from "./item.types"

const items:InventoryItem[]=[]

export function getItems(){

    return items

}

export function addItem(

    item:InventoryItem

){

    items.push(item)

}

export function findItem(

    id:string

){

    return items.find(

        item=>item.id===id

    )

}

export function removeItem(

    id:string

){

    const index=items.findIndex(

        item=>item.id===id

    )

    if(index>=0){

        items.splice(index,1)

    }

}
