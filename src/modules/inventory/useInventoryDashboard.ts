import { getInventoryDashboard } from "./dashboard.service"

export function useInventoryDashboard(){

    return{

        dashboard:getInventoryDashboard()

    }

}
