export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "{{name}}.view",
        "{{name}}.create",
        "{{name}}.update",
        "{{name}}.approve"

    ],

    staff: [

        "{{name}}.view",
        "{{name}}.create",
        "{{name}}.update"

    ],

    viewer: [

        "{{name}}.view"

    ]

}
