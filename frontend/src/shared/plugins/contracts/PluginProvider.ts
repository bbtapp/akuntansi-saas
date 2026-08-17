import type { Plugin } from "./Plugin"

export interface PluginProvider {
  getPlugins(): Plugin[]

  getPlugin(id: string): Plugin | undefined

  register(plugin: Plugin): void

  unregister(id: string): void
}
