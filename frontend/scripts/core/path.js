import path from "node:path"

export const ROOT=process.cwd()

export function resolve(...args){

return path.join(ROOT,...args)

}
