#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 2A - Smart Template Engine"
echo "========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# template-engine.js
########################################################

cat > "$ROOT/core/template-engine.js" <<'EOF'
import fs from "node:fs"
import path from "node:path"

import {
    readFile,
    writeFile,
    exists,
    createDirectory
} from "./filesystem.js"

import {
    compile
} from "./template.js"

export function renderTemplateFolder({

    templateDir,

    outputDir,

    variables,

    overwrite = false

}){

    if(!exists(templateDir)){

        throw new Error(
            "Template folder not found : " +
            templateDir
        )

    }

    createDirectory(outputDir)

    const files = fs.readdirSync(templateDir)

    for(const file of files){

        if(!file.endsWith(".tpl")){

            continue

        }

        const templatePath =
            path.join(templateDir,file)

        const templateContent =
            readFile(templatePath)

        const rendered =
            compile(
                templateContent,
                variables
            )

        const outputName =
            compile(
                file.replace(".tpl",""),
                variables
            )

        const outputFile =
            path.join(
                outputDir,
                outputName
            )

        if(
            exists(outputFile)
            &&
            !overwrite
        ){

            console.log(
                "Skip :",
                outputName
            )

            continue

        }

        writeFile(
            outputFile,
            rendered
        )

        console.log(
            "Create :",
            outputName
        )

    }

}
EOF

########################################################
# update index.js
########################################################

grep -q "template-engine" "$ROOT/core/index.js" || cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./template-engine.js"
EOF

########################################################
# template folder
########################################################

mkdir -p scripts/templates

echo ""

echo "✔ Smart Template Engine Installed"

echo ""