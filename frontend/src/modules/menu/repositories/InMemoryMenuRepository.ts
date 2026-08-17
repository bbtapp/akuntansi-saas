import type { Menu } from "../domain/Menu"
import type { MenuRepository } from "./MenuRepository"

export class InMemoryMenuRepository
  implements MenuRepository {

  private readonly menus: Menu[]

  constructor() {
    this.menus = []
  }

  async list(): Promise<Menu[]> {
    return [...this.menus]
  }

  async create(
    menu: Menu,
  ): Promise<void> {
    this.menus.push(menu)
  }

  async update(
    menu: Menu,
  ): Promise<void> {
    const index = this.menus.findIndex(
      (item) => item.id === menu.id,
    )

    if (index >= 0) {
      this.menus[index] = menu
    }
  }

  async delete(
    id: string,
  ): Promise<void> {
    const index = this.menus.findIndex(
      (item) => item.id === id,
    )

    if (index >= 0) {
      this.menus.splice(index, 1)
    }
  }

}
