import { getRoles } from "./permission.service"

export function usePermission(){

    const role=getRoles()[0]

    return{

        role,

        permissions:role.permissions

    }

}
