import fs from "node:fs"
import path from "node:path"

export function loadManifest(manifestPath){

    if(!fs.existsSync(manifestPath)){

        throw new Error(
            `Manifest not found: ${manifestPath}`
        )

    }

    return JSON.parse(
        fs.readFileSync(
            manifestPath,
            "utf8"
        )
    )

}

export function resolveTemplatePath(root,name){

    return path.join(
        root,
        "templates",
        name
    )

}
