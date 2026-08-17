import { useStudio } from "../../hooks";

export function ExplorerSearch() {

  const {

    state,

    dispatch,

  } = useStudio();

  return (

    <input

      type="text"

      placeholder="Search..."

      value={state.explorer.search}

      onChange={(e) =>

        dispatch({

          type: "SET_SEARCH",

          payload: e.target.value,

        })

      }

      className="mb-2 w-full rounded-md border px-3 py-2 text-sm"

    />

  );

}
