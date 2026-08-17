export interface ModuleMenu {
  id: string

  title: string

  path: string

  icon?: string

  order: number

  children?: ModuleMenu[]
}