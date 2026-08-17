import {
    exists
} from "./filesystem.js"

export function componentExists(
    target
) {

    return exists(target)

}

export function validateName(
    name
) {

    return /^[A-Z][A-Za-z0-9]*$/.test(
        name
    )

}

export const validateComponentName =
    validateName