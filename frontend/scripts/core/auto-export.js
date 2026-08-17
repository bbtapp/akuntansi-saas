import fs from "node:fs"
import path from "node:path"

export function autoExport(directory){

    const indexFile = path.join(directory,"index.ts")

    if(!fs.existsSync(directory)){
        return
    }

    const entries = fs.readdirSync(directory,{withFileTypes:true})

    const exports = []

    for(const entry of entries){

        if(!entry.isDirectory()){
            continue
        }

        exports.push(
            `export * from "./${entry.name}"`
        )

    }

    fs.writeFileSync(
        indexFile,
        exports.join("\n")+"\n"
    )

}
