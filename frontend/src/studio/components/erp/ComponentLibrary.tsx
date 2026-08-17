import {
  useMemo,
  useState,
} from "react";

import type { DragEvent } from "react";

import {
  studioComponentCatalog,
} from "./component-catalog";

import { useStudio } from "../../hooks/useStudio";

export function ComponentLibrary() {
  const { dispatch } = useStudio();

  const [search, setSearch] =
    useState("");

  const [category, setCategory] =
    useState("All");

  const categories = useMemo(
    () => [
      "All",
      ...Array.from(
        new Set(
          studioComponentCatalog.map(
            (item) => item.category,
          ),
        ),
      ),
    ],
    [],
  );

  const components = useMemo(() => {
    const query =
      search.trim().toLowerCase();

    return studioComponentCatalog.filter(
      (item) => {
        const matchesCategory =
          category === "All" ||
          item.category === category;

        const matchesSearch =
          !query ||
          item.name
            .toLowerCase()
            .includes(query) ||
          item.type
            .toLowerCase()
            .includes(query) ||
          item.description
            .toLowerCase()
            .includes(query);

        return (
          matchesCategory &&
          matchesSearch
        );
      },
    );
  }, [search, category]);

  function add(type: string) {
    const definition =
      studioComponentCatalog.find(
        (item) => item.type === type,
      );

    if (!definition) return;

    dispatch({
      type: "ADD_PREVIEW_COMPONENT",
      payload: {
        type: definition.type,
        props: {
          ...definition.defaultProps,
        },
        parentId: null,
      },
    });
  }

  function startDrag(
    event: DragEvent<HTMLButtonElement>,
    type: string,
  ) {
    event.dataTransfer.setData(
      "application/erp-component",
      type,
    );

    event.dataTransfer.effectAllowed =
      "copy";
  }

  return (
    <div className="border-b bg-background">
      <div className="flex items-center justify-between px-3 pt-2">
        <div className="text-[10px] font-bold tracking-widest text-muted-foreground">
          COMPONENTS
        </div>

        <div className="text-[9px] text-muted-foreground">
          {components.length}/
          {studioComponentCatalog.length}
        </div>
      </div>

      <div className="px-3 pt-2">
        <input
          value={search}
          onChange={(event) =>
            setSearch(event.target.value)
          }
          placeholder="Search component..."
          className="w-full rounded-md border bg-background px-2.5 py-1.5 text-[10px] outline-none focus:ring-2 focus:ring-primary/30"
        />
      </div>

      <div className="flex gap-1 overflow-x-auto px-3 py-2">
        {categories.map(
          (item) => (
            <button
              key={item}
              type="button"
              onClick={() =>
                setCategory(item)
              }
              className={[
                "shrink-0 rounded-full border px-2 py-1 text-[9px]",
                category === item
                  ? "bg-primary text-primary-foreground"
                  : "bg-background hover:bg-muted",
              ].join(" ")}
            >
              {item}
            </button>
          ),
        )}
      </div>

      <div className="grid grid-cols-2 gap-1.5 px-3 pb-3">
        {components.map(
          (item) => (
            <button
              key={item.type}
              type="button"
              draggable
              onDragStart={(event) =>
                startDrag(
                  event,
                  item.type,
                )
              }
              onClick={() =>
                add(item.type)
              }
              className="rounded-lg border bg-background px-2 py-2 text-left text-[10px] transition hover:-translate-y-0.5 hover:bg-muted"
              title={item.description}
            >
              <div className="font-semibold">
                {item.name}
              </div>

              <div className="mt-0.5 truncate text-[9px] text-muted-foreground">
                {item.category}
              </div>
            </button>
          ),
        )}
      </div>

      {components.length === 0 && (
        <div className="px-3 pb-3 text-center text-[10px] text-muted-foreground">
          Component tidak ditemukan.
        </div>
      )}
    </div>
  );
}
