import type { InspectorSection as Section } from "../../types";

import { useInspector } from "../../hooks";
import { InspectorProperty } from "./InspectorProperty";

interface Props {
  section: Section;
}

export function InspectorSection({ section }: Props) {

  const { toggleSection } = useInspector();

  return (

    <div className="rounded-md border">

      <button
        type="button"
        className="flex w-full items-center justify-between p-3 font-medium"
        onClick={() => toggleSection(section.id)}
      >
        <span>{section.title}</span>

        <span>
          {section.collapsed ? "▶" : "▼"}
        </span>

      </button>

      {!section.collapsed && (

        <div className="space-y-2 p-3">

          {section.properties.map(property => (

            <InspectorProperty
              key={property.id}
              property={property}
            />

          ))}

        </div>

      )}

    </div>

  );

}
