import type { ModuleDefinition } from "./module.types"

const registry = new Map<string, ModuleDefinition>()

export function registerModule(
    module: ModuleDefinition
): void {

    if (!registry.has(module.id)) {
        registry.set(module.id, module)
    }

}

export function getRegisteredModules(): ModuleDefinition[] {

    return Array.from(registry.values())

}

export function isModuleRegistered(
    id: string
): boolean {

    return registry.has(id)

}
