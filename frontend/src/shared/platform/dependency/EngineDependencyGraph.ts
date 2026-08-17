import type { EngineDependency } from "./EngineDependency"

export class EngineDependencyGraph {

  private readonly graph =
    new Map<string, string[]>()

  register(
    dependency: EngineDependency
  ): void {

    this.graph.set(
      dependency.id,
      dependency.dependsOn
    )
  }

  getDependencies(
    id: string
  ): string[] {

    return this.graph.get(id) ?? []
  }

  has(
    id: string
  ): boolean {

    return this.graph.has(id)
  }

  clear(): void {

    this.graph.clear()
  }
}
