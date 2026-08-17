import { getCurrentTheme } from "@/shared/theme"

export function Header() {

    const theme = getCurrentTheme()

    return (

        <header className="flex h-16 items-center justify-between border-b px-6">

            <div className="font-semibold">

                Dashboard

            </div>

            <div>

                Theme :
                {" "}
                {theme.name}

            </div>

        </header>

    )

}
