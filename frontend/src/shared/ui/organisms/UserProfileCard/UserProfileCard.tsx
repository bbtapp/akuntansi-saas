import type {
    UserProfileCardProps
} from "./UserProfileCard.types"

export function UserProfileCard({
    children,
    ...props
}: UserProfileCardProps){

    return (

        <section {...props}>
            {children}
        </section>

    )

}
