export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "actionGuard.view",
        "actionGuard.create",
        "actionGuard.update",
        "actionGuard.approve"

    ],

    staff: [

        "actionGuard.view",
        "actionGuard.create",
        "actionGuard.update"

    ],

    viewer: [

        "actionGuard.view"

    ]

}
