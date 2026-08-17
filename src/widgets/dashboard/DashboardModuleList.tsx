import { useDashboardModules } from "./useDashboardModules"

export function DashboardModuleList(){

    const{

        modules

    }=useDashboardModules()

    return(

        <div className="grid gap-4 md:grid-cols-3">

            {modules.map(module=>(

                <div

                    key={module.id}

                    className="rounded-lg border p-4"

                >

                    <div className="font-semibold">

                        {module.title}

                    </div>

                    <div className="text-sm opacity-70">

                        {module.version}

                    </div>

                </div>

            ))}

        </div>

    )

}
