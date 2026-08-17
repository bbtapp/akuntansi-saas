#!/usr/bin/env bash

set -e

echo ""
echo "==========================================="
echo " ERP CLI INSTALLER"
echo " Part 1 - Core"
echo "==========================================="
echo ""

ROOT="scripts"

mkdir -p "$ROOT"
mkdir -p "$ROOT/core"
mkdir -p "$ROOT/generators"
mkdir -p "$ROOT/templates"

########################################
# package.json (only if missing)
########################################

if [ ! -f package.json ]; then

cat > package.json <<'EOF'
{
  "name":"erp-cli",
  "private":true,
  "type":"module",
  "scripts":{
    "make":"node scripts/cli.js"
  }
}
EOF

fi

########################################
# cli.js
########################################

cat > "$ROOT/cli.js" <<'EOF'
#!/usr/bin/env node

import {
    title,
    info,
    success,
    error,
    validateName
} from "./core/index.js"

const [, , command, name] = process.argv

title("ERP CLI v1.0")

if(!command){

    error("Command required.")

    process.exit(1)

}

if(!name){

    error("Name required.")

    process.exit(1)

}

if(!validateName(name)){

    error("Name must be PascalCase.")

    process.exit(1)

}

info("Command : " + command)

info("Name    : " + name)

success("Parser OK")
EOF

########################################
# logger.js
########################################

cat > "$ROOT/core/logger.js" <<'EOF'
export function title(text){

console.log("")

console.log("====================================")

console.log(text)

console.log("====================================")

console.log("")

}

export function info(text){

console.log("ℹ",text)

}

export function success(text){

console.log("✔",text)

}

export function warning(text){

console.log("⚠",text)

}

export function error(text){

console.log("✖",text)

}
EOF

########################################
# filesystem.js
########################################

cat > "$ROOT/core/filesystem.js" <<'EOF'
import fs from "node:fs"

import path from "node:path"

export function exists(target){

return fs.existsSync(target)

}

export function createDirectory(dir){

if(!exists(dir)){

fs.mkdirSync(dir,{recursive:true})

}

}

export function writeFile(file,content){

createDirectory(path.dirname(file))

fs.writeFileSync(file,content)

}

export function readFile(file){

return fs.readFileSync(file,"utf8")

}
EOF

########################################
# path.js
########################################

cat > "$ROOT/core/path.js" <<'EOF'
import path from "node:path"

export const ROOT=process.cwd()

export function resolve(...args){

return path.join(ROOT,...args)

}
EOF

########################################
# validator.js
########################################

cat > "$ROOT/core/validator.js" <<'EOF'
import {exists} from "./filesystem.js"

export function componentExists(target){

return exists(target)

}

export function validateName(name){

return /^[A-Z][A-Za-z0-9]*$/.test(name)

}
EOF

########################################
# template.js
########################################

cat > "$ROOT/core/template.js" <<'EOF'
export function compile(template,variables){

let output=template

for(const key in variables){

output=output.replaceAll(

"{{"+key+"}}",

variables[key]

)

}

return output

}
EOF

########################################
# generator.js
########################################

cat > "$ROOT/core/generator.js" <<'EOF'
export function generate(){

console.log("Generator Engine Ready")

}
EOF

########################################
# index.js
########################################

cat > "$ROOT/core/index.js" <<'EOF'
export * from "./logger.js"

export * from "./filesystem.js"

export * from "./path.js"

export * from "./validator.js"

export * from "./template.js"

export * from "./generator.js"
EOF

echo ""
echo "==========================================="
echo " PART 1 FINISHED"
echo "==========================================="
echo ""

tree scripts || true