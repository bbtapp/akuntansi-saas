function write(
    prefix,
    ...message
) {

    console.log(
        prefix,
        ...message
    )

}

export function info(
    ...message
) {

    write(
        "ℹ",
        ...message
    )

}

export function success(
    ...message
) {

    write(
        "✔",
        ...message
    )

}

export function warn(
    ...message
) {

    write(
        "⚠",
        ...message
    )

}

export function error(
    ...message
) {

    console.error(
        "✖",
        ...message
    )

}