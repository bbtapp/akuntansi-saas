import { useThemeSwitcher } from "./useThemeSwitcher"

export function ThemeSwitcher(){

    const{

        themes,

        current,

        select

    }=useThemeSwitcher()

    return(

        <select

            className="rounded-md border px-2 py-1"

            value={current.id}

            onChange={(e)=>select(e.target.value)}

        >

            {themes.map(theme=>(

                <option

                    key={theme.id}

                    value={theme.id}

                >

                    {theme.name}

                </option>

            ))}

        </select>

    )

}
