import { dispatch } from "./dispatcher.js"

export async function composeModule(name){

    console.log("")
    console.log("Building ERP Module :",name)
    console.log("")

    const generators=[

        "module",

        "crud",

        "route",

        "workspace",

        "navigation",

        "permission"

    ]

    for(const generator of generators){

        console.log(
            "→",
            generator
        )

        await dispatch(
            generator,
            name
        )

    }

    console.log("")
    console.log(
        "ERP Module Created Successfully"
    )
    console.log("")

}
