import { useDashboard } from "./dashboard-runtime.service"

export function DashboardRuntime(){

    const dashboard = useDashboard()

    return(

        <div className="space-y-6">

            <div>

                <h1 className="text-2xl font-bold">

                    {dashboard.title}

                </h1>

                <p className="text-sm opacity-70">

                    Version {dashboard.version}

                </p>

            </div>

            <div className="grid gap-4 md:grid-cols-3">

                <div className="rounded-lg border p-4">

                    <div className="text-sm">

                        Workspace

                    </div>

                    <div className="font-semibold">

                        {dashboard.workspace}

                    </div>

                </div>

                <div className="rounded-lg border p-4">

                    <div className="text-sm">

                        Theme

                    </div>

                    <div className="font-semibold">

                        {dashboard.theme}

                    </div>

                </div>

                <div className="rounded-lg border p-4">

                    <div className="text-sm">

                        Modules

                    </div>

                    <div className="font-semibold">

                        {dashboard.totalModules}

                    </div>

                </div>

            </div>

        </div>

    )

}
