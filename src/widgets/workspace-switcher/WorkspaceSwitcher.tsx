import { useWorkspaceSwitcher } from "./useWorkspaceSwitcher"

export function WorkspaceSwitcher(){

    const{

        current,

        workspaces,

        select

    }=useWorkspaceSwitcher()

    return(

        <select
            value={current.id}
            onChange={(e)=>select(e.target.value)}
            className="rounded-md border px-2 py-1"
        >

            {workspaces.map(workspace=>(

                <option
                    key={workspace.id}
                    value={workspace.id}
                >

                    {workspace.name}

                </option>

            ))}

        </select>

    )

}
