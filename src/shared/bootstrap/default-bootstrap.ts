import { registerBootstrap } from "./bootstrap.registry"

registerBootstrap({

    id:"runtime",

    execute(){

        console.log("Runtime initialized")

    }

})

registerBootstrap({

    id:"theme",

    execute(){

        console.log("Theme initialized")

    }

})

registerBootstrap({

    id:"workspace",

    execute(){

        console.log("Workspace initialized")

    }

})
