import fs from "node:fs"
import path from "node:path"

import {
    exists,
    createDirectory,
    readFile,
    writeFile
} from "./filesystem.js"

import {
    compile
} from "./template.js"

import {
    info
} from "./logger.js"

function walk(directory) {

    const entries = fs.readdirSync(directory, {
        withFileTypes: true
    })

    const files = []

    for (const entry of entries) {

        const fullPath = path.join(
            directory,
            entry.name
        )

        if (entry.isDirectory()) {

            files.push(
                ...walk(fullPath)
            )

            continue

        }

        files.push(fullPath)

    }

    return files

}

function isEmptyFile(filePath) {

    if (!exists(filePath)) {
        return true
    }

    const stat = fs.statSync(filePath)

    if (stat.size === 0) {
        return true
    }

    return readFile(filePath)
        .trim()
        .length === 0

}

export function renderTemplateFolder({

    templateDir,

    outputDir,

    variables,

    overwrite = false

}) {

    if (!exists(templateDir)) {

        throw new Error(
            `Template folder not found: ${templateDir}`
        )

    }

    createDirectory(outputDir)

    const templates = walk(templateDir)

    for (const templateFile of templates) {

        if (!templateFile.endsWith(".tpl")) {
            continue
        }

        const relative = path.relative(
            templateDir,
            templateFile
        )

        const outputRelative = compile(
            relative.replace(".tpl", ""),
            variables
        )

        const destination = path.join(
            outputDir,
            outputRelative
        )

        createDirectory(
            path.dirname(destination)
        )

        let action = "Create"

        if (exists(destination)) {

            if (overwrite) {

                action = "Overwrite"

            } else if (isEmptyFile(destination)) {

                action = "Regenerate"

            } else {

                info(
                    "Skip:",
                    outputRelative
                )

                continue

            }

        }

        const template = readFile(
            templateFile
        )

        const rendered = compile(
            template,
            variables
        )

        writeFile(
            destination,
            rendered
        )

        info(
            `${action}:`,
            outputRelative
        )

    }

}