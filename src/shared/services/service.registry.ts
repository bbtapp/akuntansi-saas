import type { ServiceDefinition } from "./service.types"

const registry = new Map<string, unknown>()

export function registerService<T>(

    service:ServiceDefinition<T>

){

    registry.set(

        service.id,

        service.instance

    )

}

export function getService<T>(

    id:string

){

    return registry.get(id) as T | undefined

}

export function hasService(

    id:string

){

    return registry.has(id)

}

export function getServices(){

    return Array.from(

        registry.keys()

    )

}
