import {
    dispatch
} from "./dispatcher.js"

export class Kernel {

    async run(args) {

        const [

            type,

            name,

            ...flags

        ] = args

        if (!type) {

            throw new Error(

                "Generator is required."

            )

        }

        if (!name) {

            throw new Error(

                "Component name is required."

            )

        }

        const overwrite =

            flags.includes("--overwrite") ||

            flags.includes("--force")

        return dispatch(

            type,

            name,

            {

                overwrite

            }

        )

    }

}