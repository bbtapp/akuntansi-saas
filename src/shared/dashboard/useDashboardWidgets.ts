import { loadDashboardWidgets } from "./widget-loader"

export function useDashboardWidgets(){

    return{

        widgets:loadDashboardWidgets()

    }

}
