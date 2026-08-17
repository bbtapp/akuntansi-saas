#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "========================================="
echo " ERP CLI"
echo " Part 3A - Generator Registry"
echo "========================================="
echo ""

mkdir -p "$ROOT/config"

########################################################
# registry.js
########################################################

cat > "$ROOT/config/registry.js" <<'EOF'
export const registry = {

    atom:{

        template:"atom",

        output:"src/shared/ui/atoms"

    },

    molecule:{

        template:"molecule",

        output:"src/shared/ui/molecules"

    },

    organism:{

        template:"organism",

        output:"src/shared/ui/organisms"

    },

    "erp-component":{

        template:"erp-component",

        output:"src/shared/ui/erp"

    },

    module:{

        template:"module",

        output:"src/modules"

    },

    page:{

        template:"page",

        output:"src/pages"

    },

    service:{

        template:"service",

        output:"src/shared/services"

    },

    store:{

        template:"store",

        output:"src/shared/stores"

    },

    hook:{

        template:"hook",

        output:"src/shared/hooks"

    },

    crud:{

        template:"crud",

        output:"src/shared/crud"

    }

}
EOF

########################################################
# export config
########################################################

cat > "$ROOT/config/index.js" <<'EOF'
export * from "./registry.js"
EOF

echo ""
echo "✔ Generator Registry Installed"
echo ""