#!/usr/bin/env bash

set -e

echo "=================================="
echo " ERP CLI Bootstrap"
echo "=================================="

mkdir -p scripts/core
mkdir -p scripts/generators
mkdir -p scripts/templates

########################################
# logger.js
########################################

cat > scripts/core/logger.js <<'EOF'
export function title(text) {
  console.log("")
  console.log("===================================")
  console.log(` ERP CLI • ${text}`)
  console.log("===================================")
  console.log("")
}

export function info(message) {
  console.log(`ℹ️  ${message}`)
}

export function success(message) {
  console.log(`✅ ${message}`)
}

export function warning(message) {
  console.log(`⚠️  ${message}`)
}

export function error(message) {
  console.error(`❌ ${message}`)
}
EOF

########################################
# filesystem.js
########################################

cat > scripts/core/filesystem.js <<'EOF'
import fs from "node:fs"
import path from "node:path"

export function exists(target) {
  return fs.existsSync(target)
}

export function createDirectory(dir) {
  if (!exists(dir)) {
    fs.mkdirSync(dir, { recursive: true })
  }
}

export function writeFile(file, content) {
  createDirectory(path.dirname(file))
  fs.writeFileSync(file, content, "utf8")
}

export function readFile(file) {
  return fs.readFileSync(file, "utf8")
}
EOF

########################################
# path.js
########################################

cat > scripts/core/path.js <<'EOF'
import path from "node:path"

export const ROOT = process.cwd()

export function resolve(...segments) {
  return path.join(ROOT, ...segments)
}
EOF

########################################
# validator.js
########################################

cat > scripts/core/validator.js <<'EOF'
import { exists } from "./filesystem.js"

export function componentExists(target) {
  return exists(target)
}

export function validateName(name) {
  return /^[A-Z][A-Za-z0-9]*$/.test(name)
}
EOF

########################################
# template.js
########################################

cat > scripts/core/template.js <<'EOF'
export function compile(template, variables) {
  let output = template

  for (const [key, value] of Object.entries(variables)) {
    output = output.replaceAll(`{{${key}}}`, value)
  }

  return output
}
EOF

########################################
# index.js
########################################

cat > scripts/core/index.js <<'EOF'
export * from "./logger.js"
export * from "./filesystem.js"
export * from "./validator.js"
export * from "./template.js"
export * from "./path.js"
EOF

########################################
# cli.js
########################################

cat > scripts/cli.js <<'EOF'
#!/usr/bin/env node

import {
  title,
  info,
  success,
  error,
  validateName,
} from "./core/index.js"

const [, , command, name] = process.argv

title("v1.0")

if (!command) {
  error("Command is required.")
  process.exit(1)
}

if (!name) {
  error("Name is required.")
  process.exit(1)
}

if (!validateName(name)) {
  error("Component name must use PascalCase.")
  process.exit(1)
}

info(`Command : ${command}`)
info(`Name    : ${name}`)

success("Parser Success")
EOF

echo ""
echo "✅ ERP CLI Core berhasil dibuat."
echo ""
echo "Struktur:"
echo ""
tree scripts