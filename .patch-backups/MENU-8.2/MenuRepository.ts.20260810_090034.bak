import type { Menu } from "../domain/Menu"

export interface MenuRepository {
  list(): Promise<Menu[]>

  create(menu: Menu): Promise<void>

  update(menu: Menu): Promise<void>

  delete(id: string): Promise<void>
}
