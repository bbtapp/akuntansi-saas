#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 2B - Generic Generator Engine"
echo "========================================="
echo ""

mkdir -p "$ROOT/core"

########################################################
# generator-engine.js
########################################################

cat > "$ROOT/core/generator-engine.js" <<'EOF'
import path from "node:path"

import {
    createDirectory,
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

}){

    validateComponentName(name)

    const templateDir =
        path.join(
            "scripts",
            "templates",
            type
        )

    if(!exists(templateDir)){

        throw new Error(
            "Template not found : " +
            templateDir
        )

    }

    createDirectory(destination)

    renderTemplateFolder({

        templateDir,

        outputDir: destination,

        overwrite,

        variables:{

            NAME:name,

            name:
                name.charAt(0).toLowerCase() +
                name.slice(1)

        }

    })

}
EOF

########################################################
# update core exports
########################################################

grep -q "generator-engine" "$ROOT/core/index.js" || cat >> "$ROOT/core/index.js" <<'EOF'

export * from "./generator-engine.js"
EOF

########################################################
# create generators folder
########################################################

mkdir -p "$ROOT/generators"

########################################################
# base-generator.js
########################################################

cat > "$ROOT/generators/base-generator.js" <<'EOF'
import {
    generate
} from "../core/generator-engine.js"

export function createGenerator(type){

    return function({

        name,

        destination,

        overwrite

    }){

        generate({

            type,

            name,

            destination,

            overwrite

        })

    }

}
EOF

echo ""
echo "✔ Generic Generator Engine Installed"
echo ""