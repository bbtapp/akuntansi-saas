import { NavigationService } from "@/shared/services/navigation.service"

export function useNavigation() {
  return {
    menus: NavigationService.getMenus(),
  }
}