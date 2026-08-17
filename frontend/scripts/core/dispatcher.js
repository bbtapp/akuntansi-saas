import path from "node:path"

import {
    registry
} from "../config/index.js"

import {
    generate
} from "./generator-engine.js"

export function dispatch(

    type,

    name,

    options = {}

) {

    const config = registry[type]

    if (!config) {

        throw new Error(

            `Unknown generator: ${type}`

        )

    }

    const destination = path.join(

        process.cwd(),

        config.output,

        name

    )

    return generate({

        type: config.template,

        name,

        destination,

        overwrite:
            options.overwrite ?? false

    })

}