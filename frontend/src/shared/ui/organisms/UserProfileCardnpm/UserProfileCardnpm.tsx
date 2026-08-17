import type {
    UserProfileCardnpmProps
} from "./UserProfileCardnpm.types"

export function UserProfileCardnpm({
    children,
    ...props
}: UserProfileCardnpmProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
