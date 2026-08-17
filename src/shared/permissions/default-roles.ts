import type { Role } from "./permission.types"

export const defaultRoles:Role[]=[

    {

        id:"admin",

        name:"Administrator",

        permissions:["*"]

    },

    {

        id:"staff",

        name:"Staff",

        permissions:[

            "dashboard.view",

            "inventory.view",

            "sales.view"

        ]

    }

]
