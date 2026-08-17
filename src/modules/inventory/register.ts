import { registerModule } from "@/shared/modules"

import { inventoryModule } from "./manifest"

export function registerInventoryModule(){

    registerModule(

        inventoryModule

    )

}
