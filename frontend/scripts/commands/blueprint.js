#!/usr/bin/env node

import { blueprints } from "../blueprints/index.js"

const [name] = process.argv.slice(2)

if (!name) {

    throw new Error("Blueprint name is required.")

}

const blueprint = blueprints[name]

if (!blueprint) {

    throw new Error(`Unknown blueprint: ${name}`)

}

console.log(`🚀 Building ${name} Blueprint...\n`)

await blueprint()

console.log(`\n✅ ${name} Blueprint Finished`)