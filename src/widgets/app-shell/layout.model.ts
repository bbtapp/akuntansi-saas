import { useAppShell } from "./app-shell.model"

export function useLayoutModel(){

    const app = useAppShell()

    return{

        title:app.application.name,

        workspace:app.workspace.name,

        theme:app.theme.name,

        moduleCount:app.modules.length

    }

}
