import { defaultRoles } from "./default-roles"

export function getRoles(){

    return defaultRoles

}

export function hasPermission(

    permissions:string[],

    permission:string

){

    return (

        permissions.includes("*") ||

        permissions.includes(permission)

    )

}
