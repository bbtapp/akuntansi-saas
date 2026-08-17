import { getHeaderActions } from "@/shared/header"

export function HeaderActions() {

    const actions = getHeaderActions()

    return (
        <div className="flex items-center gap-2">

            {actions.map(action => (

                <button
                    key={action.id}
                    className="rounded border px-3 py-2 text-sm"
                >
                    {action.title}
                </button>

            ))}

        </div>
    )
}
