import type { Menu } from "../domain/Menu"
import type { MenuRepository } from "../repositories/MenuRepository"

export class MenuService {

  private readonly repository: MenuRepository

  constructor(
    repository: MenuRepository,
  ) {
    this.repository = repository
  }

  list(): Promise<Menu[]> {
    return this.repository.list()
  }

  create(
    menu: Menu,
  ): Promise<void> {
    return this.repository.create(menu)
  }

  update(
    menu: Menu,
  ): Promise<void> {
    return this.repository.update(menu)
  }

  delete(
    id: string,
  ): Promise<void> {
    return this.repository.delete(id)
  }

}
