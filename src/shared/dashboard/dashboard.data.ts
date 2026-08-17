import type {
    DashboardCard,
    QuickAction,
    Activity
} from "./dashboard.types"

export const dashboardCards:DashboardCard[]=[

    {
        id:"sales",
        title:"Sales",
        value:"0"
    },

    {
        id:"purchase",
        title:"Purchase",
        value:"0"
    },

    {
        id:"inventory",
        title:"Inventory",
        value:"0"
    }

]

export const quickActions:QuickAction[]=[

    {
        id:"invoice",
        title:"Create Invoice"
    },

    {
        id:"customer",
        title:"New Customer"
    }

]

export const recentActivities:Activity[]=[]

