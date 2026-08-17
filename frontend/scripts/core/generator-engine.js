import path from "node:path"

import {
    exists
} from "./filesystem.js"

import {
    renderTemplateFolder
} from "./template-engine.js"

import {
    validateComponentName
} from "./validator.js"

export function generate({

    type,

    name,

    destination,

    overwrite = false

}) {

    if (!validateComponentName(name)) {

        throw new Error(

            `Invalid component name: ${name}`

        )

    }

    const templateDir = path.join(

        process.cwd(),

        "scripts",

        "templates",

        type

    )

    if (!exists(templateDir)) {

        throw new Error(

            `Template "${type}" not found`

        )

    }

    renderTemplateFolder({

        templateDir,

        outputDir: destination,

        overwrite,

        variables: {

            NAME: name,

            name:
                name.charAt(0).toLowerCase() +
                name.slice(1)

        }

    })

}