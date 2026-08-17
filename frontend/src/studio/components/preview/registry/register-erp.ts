import {
  registerRenderer,
} from "./component-registry";

import {
  rendererMap,
} from "../../erp/ERPRenderers";

export function registerERPRenderers() {
  Object.entries(rendererMap).forEach(
    ([type, renderer]) => {
      registerRenderer(
        type,
        renderer,
      );
    },
  );
}
