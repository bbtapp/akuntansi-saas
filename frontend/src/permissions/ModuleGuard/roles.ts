export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "moduleGuard.view",
        "moduleGuard.create",
        "moduleGuard.update",
        "moduleGuard.approve"

    ],

    staff: [

        "moduleGuard.view",
        "moduleGuard.create",
        "moduleGuard.update"

    ],

    viewer: [

        "moduleGuard.view"

    ]

}
