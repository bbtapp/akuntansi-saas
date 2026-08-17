import {
    getThemes,
    getCurrentTheme,
    setCurrentTheme
} from "@/shared/theme"

export function useThemeSwitcher(){

    return{

        themes:getThemes(),

        current:getCurrentTheme(),

        select:setCurrentTheme

    }

}
