import { registerInventoryModule } from "./register"

let bootstrapped = false

export function bootstrapInventory(){

    if(bootstrapped){

        return

    }

    registerInventoryModule()

    bootstrapped = true

}
