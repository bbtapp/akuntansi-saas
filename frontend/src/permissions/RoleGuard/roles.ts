export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "roleGuard.view",
        "roleGuard.create",
        "roleGuard.update",
        "roleGuard.approve"

    ],

    staff: [

        "roleGuard.view",
        "roleGuard.create",
        "roleGuard.update"

    ],

    viewer: [

        "roleGuard.view"

    ]

}
