import type { InspectorProperty } from "../../../types";

import { useInspector } from "../../../hooks";

interface Props {
  property: InspectorProperty;
}

export function TextEditor({ property }: Props) {

  const { updateProperty } = useInspector();

  return (

    <input
      type="text"
      value={String(property.value ?? "")}
      onChange={(e) =>
        updateProperty(
          property.id,
          e.target.value,
        )
      }
      className="w-full rounded-md border px-3 py-2 text-sm"
    />

  );

}
