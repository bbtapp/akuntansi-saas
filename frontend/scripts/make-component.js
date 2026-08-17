#!/usr/bin/env node

import fs from "node:fs"
import path from "node:path"

const [, , type, name] = process.argv

if (!type || !name) {
  console.log(`
Usage:

npm run make:component atom Button
npm run make:component molecule SearchBar
npm run make:component organism DataTable
npm run make:component erp CurrencyField
`)
  process.exit(1)
}

const directories = {
  atom: "src/shared/ui/atoms",
  molecule: "src/shared/ui/molecules",
  organism: "src/shared/ui/organisms",
  erp: "src/shared/ui/erp",
}

const baseDir = directories[type]

if (!baseDir) {
  console.error(`Unknown component type: ${type}`)
  process.exit(1)
}

const componentDir = path.join(baseDir, name)

fs.mkdirSync(componentDir, {
  recursive: true,
})

const component = `import type { ${name}Props } from "./${name}.types"

export function ${name}(props: ${name}Props) {
  return (
    <div>
      ${name}
    </div>
  )
}
`

const types = `export interface ${name}Props {

}
`

const index = `export { ${name} } from "./${name}"

export type { ${name}Props } from "./${name}.types"
`

fs.writeFileSync(
  path.join(componentDir, `${name}.tsx`),
  component
)

fs.writeFileSync(
  path.join(componentDir, `${name}.types.ts`),
  types
)

fs.writeFileSync(
  path.join(componentDir, "index.ts"),
  index
)

console.log(`✅ Created ${componentDir}`)