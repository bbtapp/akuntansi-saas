#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 2E - Recursive Template Engine"
echo "========================================="
echo ""

########################################################
# template-engine.js (replace)
########################################################

cat > "$ROOT/core/template-engine.js" <<'EOF'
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

function walk(directory){

    const entries =
        fs.readdirSync(directory,{
            withFileTypes:true
        })

    let files=[]

    for(const entry of entries){

        const fullPath=
            path.join(
                directory,
                entry.name
            )

        if(entry.isDirectory()){

            files.push(
                ...walk(fullPath)
            )

            continue

        }

        files.push(fullPath)

    }

    return files

}

export function renderTemplateFolder({

    templateDir,

    outputDir,

    variables,

    overwrite=false

}){

    if(!exists(templateDir)){

        throw new Error(
            "Template folder not found : "+
            templateDir
        )

    }

    createDirectory(outputDir)

    const templates=
        walk(templateDir)

    for(const templateFile of templates){

        if(!templateFile.endsWith(".tpl")){

            continue

        }

        const relative=

            path.relative(
                templateDir,
                templateFile
            )

        const outputRelative=

            compile(
                relative.replace(".tpl",""),
                variables
            )

        const destination=

            path.join(
                outputDir,
                outputRelative
            )

        createDirectory(
            path.dirname(destination)
        )

        if(
            exists(destination)
            &&
            !overwrite
        ){

            console.log(
                "Skip:",
                outputRelative
            )

            continue

        }

        const rendered=

            compile(
                readFile(templateFile),
                variables
            )

        writeFile(
            destination,
            rendered
        )

        console.log(
            "Create:",
            outputRelative
        )

    }

}
EOF

echo ""
echo "✔ Recursive Smart Template Engine Installed"
echo ""