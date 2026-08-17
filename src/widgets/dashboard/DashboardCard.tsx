interface Props{

    title:string

    value:string

}

export function DashboardCard({

    title,

    value

}:Props){

    return(

        <div className="rounded-lg border bg-white p-4">

            <div className="text-sm text-gray-500">

                {title}

            </div>

            <div className="mt-2 text-2xl font-bold">

                {value}

            </div>

        </div>

    )

}
