import type { InspectorProperty as Property } from "../../types";

import { getPropertyEditor } from "./editors/registry";

interface Props {
  property: Property;
}

export function InspectorProperty({ property }: Props) {

  const Editor = getPropertyEditor(property.type);

  return (

    <div className="space-y-1">

      <label className="text-xs font-medium">
        {property.label}
      </label>

      {Editor ? (

        <Editor property={property} />

      ) : (

        <div className="rounded border border-dashed p-2 text-xs text-muted-foreground">
          No editor registered for "{property.type}"
        </div>

      )}

    </div>

  );

}
