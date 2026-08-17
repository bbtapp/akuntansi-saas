import fs from "node:fs"
import path from "node:path"

export function loadPlugins(root="scripts/plugins"){

    if(!fs.existsSync(root)){

        return []

    }

    const plugins=[]

    for(const folder of fs.readdirSync(root)){

        const manifest=path.join(
            root,
            folder,
            "plugin.json"
        )

        if(!fs.existsSync(manifest)){

            continue

        }

        plugins.push(

            JSON.parse(
                fs.readFileSync(
                    manifest,
                    "utf8"
                )
            )

        )

    }

    return plugins

}
