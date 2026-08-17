import type { Plugin } from "../contracts"

export class PluginRegistry {
  private readonly plugins = new Map<string, Plugin>()

  register(plugin: Plugin): void {
    this.plugins.set(plugin.id, plugin)
  }

  unregister(id: string): void {
    this.plugins.delete(id)
  }

  get(id: string): Plugin | undefined {
    return this.plugins.get(id)
  }

  has(id: string): boolean {
    return this.plugins.has(id)
  }

  getAll(): Plugin[] {
    return [...this.plugins.values()]
  }

  clear(): void {
    this.plugins.clear()
  }
}
