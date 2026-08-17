export interface Menu {
  id: string

  title: string

  path: string

  icon: string

  parentId: string | null

  order: number

  enabled: boolean

  component?: string | null

  children?: Menu[]
}
