import { SearchBox } from "./SearchBox"
import { HeaderActions } from "./HeaderActions"

export function HeaderRuntime() {

    return (

        <header className="flex items-center justify-between border-b bg-white p-4">

            <SearchBox />

            <HeaderActions />

        </header>

    )

}
