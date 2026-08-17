import { useInspector } from "../../hooks";
import { InspectorSection } from "./InspectorSection";

export function InspectorPanel() {

  const { sections } = useInspector();

  return (

    <div className="space-y-2">

      {sections.map(section => (

        <InspectorSection
          key={section.id}
          section={section}
        />

      ))}

    </div>

  );

}
