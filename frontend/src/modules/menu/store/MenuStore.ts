import type { Menu } from "../domain/Menu"

import { MenuService } from "../services/MenuService"
import { ApiMenuRepository } from "../repositories/ApiMenuRepository"

export const MENU_CHANGED_EVENT = "erp-menu-changed"

function notifyMenuChanged(): void {
  if (typeof window !== "undefined") {
    window.dispatchEvent(
      new CustomEvent(MENU_CHANGED_EVENT),
    )
  }
}

export interface MenuStoreState {
  menus: Menu[]
  loading: boolean
}

export class MenuStore {

  private readonly service: MenuService

  private state: MenuStoreState = {
    menus: [],
    loading: false,
  }

  constructor(
    service?: MenuService,
  ) {
    this.service =
      service ??
      new MenuService(
        new ApiMenuRepository(),
      )
  }

  getState(): MenuStoreState {
    return {
      ...this.state,
      menus: [...this.state.menus],
    }
  }

  async load(): Promise<void> {
    this.state.loading = true

    this.state.menus =
      await this.service.list()

    this.state.loading = false
  }

  async create(
    menu: Menu,
  ): Promise<void> {
    await this.service.create(menu)
    await this.load()
    notifyMenuChanged()
  }

  async update(
    menu: Menu,
  ): Promise<void> {
    await this.service.update(menu)
    await this.load()
    notifyMenuChanged()
  }

  async delete(
    id: string,
  ): Promise<void> {
    await this.service.delete(id)
    await this.load()
    notifyMenuChanged()
  }

}
