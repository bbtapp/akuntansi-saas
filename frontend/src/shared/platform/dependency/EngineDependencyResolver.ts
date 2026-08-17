import { EngineDependencyGraph } from "./EngineDependencyGraph"

export class EngineDependencyResolver {
  private readonly graph: EngineDependencyGraph

  constructor(graph: EngineDependencyGraph) {
    this.graph = graph
  }

  resolve(ids: string[]): string[] {
    const visited = new Set<string>()
    const visiting = new Set<string>()
    const result: string[] = []

    const visit = (id: string) => {
      if (visited.has(id)) {
        return
      }

      if (visiting.has(id)) {
        throw new Error(
          `Circular dependency detected: ${id}`,
        )
      }

      visiting.add(id)

      const dependencies =
        this.graph.getDependencies(id)

      for (const dependency of dependencies) {
        visit(dependency)
      }

      visiting.delete(id)
      visited.add(id)

      result.push(id)
    }

    for (const id of ids) {
      visit(id)
    }

    return result
  }
}
