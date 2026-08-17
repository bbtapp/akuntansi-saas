import { quickActions } from "@/shared/dashboard/dashboard.data"

export function QuickActions(){

    return(

        <div className="rounded-lg border bg-white p-4">

            <h2 className="mb-4 font-semibold">

                Quick Actions

            </h2>

            <div className="flex flex-wrap gap-2">

                {quickActions.map(action=>(

                    <button
                        key={action.id}
                        className="rounded border px-3 py-2"
                    >
                        {action.title}
                    </button>

                ))}

            </div>

        </div>

    )

}
