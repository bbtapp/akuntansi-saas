import type { ModuleDefinition } from "./module.types"

export const modules:ModuleDefinition[]=[

    {

        id:"dashboard",

        name:"Dashboard",

        version:"1.0.0",

        enabled:true

    },

    {

        id:"inventory",

        name:"Inventory",

        version:"1.0.0",

        permission:"inventory.view",

        enabled:true

    },

    {

        id:"sales",

        name:"Sales",

        version:"1.0.0",

        permission:"sales.view",

        enabled:true

    },

    {

        id:"purchase",

        name:"Purchase",

        version:"1.0.0",

        permission:"purchase.view",

        enabled:true

    },

    {

        id:"finance",

        name:"Finance",

        version:"1.0.0",

        permission:"finance.view",

        enabled:true

    },

    {

        id:"accounting",

        name:"Accounting",

        version:"1.0.0",

        permission:"accounting.view",

        enabled:true

    }

]
