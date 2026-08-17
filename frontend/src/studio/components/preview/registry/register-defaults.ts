import {
  hasRenderer,
  registerRenderer,
} from "./component-registry";

import { DefaultRenderer } from "./DefaultRenderer";

export function registerDefaultRenderers() {

  if (!hasRenderer("__default__")) {

    registerRenderer(
      "__default__",
      DefaultRenderer,
    );

  }

}
