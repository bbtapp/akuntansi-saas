import { PluginRegistry } from "../registry"

import type { Plugin } from "../contracts"

export class PluginService {
  private readonly registry: PluginRegistry

  constructor(registry: PluginRegistry) {
    this.registry = registry
  }

  register(plugin: Plugin): void {
    this.registry.register(plugin)
  }

  unregister(id: string): void {
    this.registry.unregister(id)
  }

  get(id: string) {
    return this.registry.get(id)
  }

  getAll() {
    return this.registry.getAll()
  }
}
