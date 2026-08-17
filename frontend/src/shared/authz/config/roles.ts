import type { Role } from "../contracts"

export const roles: Role[] = [

{

id:"admin",

name:"Administrator",

permissions:[

"*"

]

},

{

id:"staff",

name:"Staff",

permissions:[

"dashboard.read",

"sales.read",

"inventory.read"

]

}

]