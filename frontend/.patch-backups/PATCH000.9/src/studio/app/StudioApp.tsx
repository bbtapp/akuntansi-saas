import { StudioProvider } from "../state";

import { StudioLayout } from "./StudioLayout";

import { Explorer } from "../components/explorer";
import { Preview } from "../components/preview";
import { Inspector } from "../components/inspector";
import { Toolbar } from "../components/toolbar";

export function StudioApp() {

  return (

    <StudioProvider>

      <StudioLayout

        toolbar={<Toolbar />}

        explorer={<Explorer />}

        preview={<Preview />}

        inspector={<Inspector />}

      />

    </StudioProvider>

  );

}
