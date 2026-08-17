#!/usr/bin/env node

import { Kernel } from "../core/kernel.js"

const kernel = new Kernel()

await kernel.run(
    process.argv.slice(2)
)