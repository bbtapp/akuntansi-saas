import { registerService } from "./service.registry"

export function bootstrapServices(){

    registerService({

        id:"runtime",

        instance:{}

    })

}
