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
