export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "permissionGuard.view",
        "permissionGuard.create",
        "permissionGuard.update",
        "permissionGuard.approve"

    ],

    staff: [

        "permissionGuard.view",
        "permissionGuard.create",
        "permissionGuard.update"

    ],

    viewer: [

        "permissionGuard.view"

    ]

}
