export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "authGuard.view",
        "authGuard.create",
        "authGuard.update",
        "authGuard.approve"

    ],

    staff: [

        "authGuard.view",
        "authGuard.create",
        "authGuard.update"

    ],

    viewer: [

        "authGuard.view"

    ]

}
