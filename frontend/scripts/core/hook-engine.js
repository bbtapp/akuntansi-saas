const hooks = new Map()

export function registerHook(event, callback){

    if(!hooks.has(event)){

        hooks.set(event, [])

    }

    hooks.get(event).push(callback)

}

export async function runHook(event, context){

    const callbacks = hooks.get(event) ?? []

    for(const callback of callbacks){

        await callback(context)

    }

}
