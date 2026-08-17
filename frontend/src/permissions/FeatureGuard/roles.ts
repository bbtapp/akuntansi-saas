export const defaultRoles = {

    admin: [

        "*"

    ],

    manager: [

        "featureGuard.view",
        "featureGuard.create",
        "featureGuard.update",
        "featureGuard.approve"

    ],

    staff: [

        "featureGuard.view",
        "featureGuard.create",
        "featureGuard.update"

    ],

    viewer: [

        "featureGuard.view"

    ]

}
