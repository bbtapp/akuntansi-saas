import type { ExplorerNode } from "../../types";

import { useStudio } from "../../hooks";

interface Props {

  node: ExplorerNode;

  depth: number;

}

export function ExplorerNode({

  node,

  depth,

}: Props) {

  const {

    state,

    dispatch,

  } = useStudio();

  const expanded =

    state.explorer?.expandedIds.includes(node.id) ?? false;

  const selected =

    state.explorer?.selectedId === node.id;

  return (

    <button

      type="button"

      onClick={() => {

        dispatch({

          type: "SELECT_NODE",

          payload: node.id,

        });

      }}

      style={{

        paddingLeft:

          depth * 16 + 12,

      }}

      className={`

        flex

        w-full

        items-center

        rounded-md

        py-2

        text-sm

        transition-colors

        ${selected ? "bg-primary text-primary-foreground" : "hover:bg-muted"}

      `}

    >

      {

        node.children?.length ? (

          <span

            className="mr-2"

            onClick={(e) => {

              e.stopPropagation();

              dispatch({

                type: "TOGGLE_NODE",

                payload: node.id,

              });

            }}

          >

            {expanded ? "▼" : "▶"}

          </span>

        ) : (

          <span className="mr-2 w-4" />

        )

      }

      {

        node.icon && (

          <span className="mr-2">

            {node.icon}

          </span>

        )

      }

      {node.name}

    </button>

  );

}
