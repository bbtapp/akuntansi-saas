import fs from "node:fs"
import path from "node:path"

export function exists(target) {

    return fs.existsSync(target)

}

export function createDirectory(directory) {

    fs.mkdirSync(directory, {
        recursive: true
    })

}

export function readFile(file) {

    return fs.readFileSync(
        file,
        "utf8"
    )

}

export function writeFile(file, content) {

    createDirectory(
        path.dirname(file)
    )

    fs.writeFileSync(
        file,
        content,
        "utf8"
    )

}

export function remove(target) {

    if (!exists(target)) {
        return
    }

    fs.rmSync(target, {
        recursive: true,
        force: true
    })

}

export function copy(source, destination) {

    createDirectory(
        path.dirname(destination)
    )

    fs.copyFileSync(
        source,
        destination
    )

}