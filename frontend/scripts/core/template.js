export function compile(
    template,
    variables = {}
) {

    return template.replace(

        /\{\{(.*?)\}\}/g,

        (_, key) => {

            const value =
                variables[key.trim()]

            return value ?? ""

        }

    )

}