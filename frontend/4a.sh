#!/usr/bin/env bash

set -e

ROOT="scripts"

echo ""
echo "==========================================="
echo " ERP CLI"
echo " Part 4A - ERP Blueprint Generator"
echo "==========================================="
echo ""

mkdir -p "$ROOT/templates/module"

###############################################
# Module Manifest
###############################################

cat > "$ROOT/templates/module/module.json.tpl" <<'EOF'
{

    "name":"{{NAME}}",

    "version":"1.0.0",

    "workspace":"default",

    "enabled":true,

    "navigation":{

        "title":"{{NAME}}",

        "icon":"Package",

        "order":100

    }

}
EOF

###############################################
# module.ts
###############################################

cat > "$ROOT/templates/module/module.ts.tpl" <<'EOF'
export const moduleDefinition={

    id:"{{name}}",

    name:"{{NAME}}",

    version:"1.0.0",

    enabled:true

}
EOF

###############################################
# navigation.ts
###############################################

cat > "$ROOT/templates/module/navigation.ts.tpl" <<'EOF'
export const navigation={

    id:"{{name}}",

    title:"{{NAME}}",

    icon:"Package",

    order:100,

    path:"/{{name}}"

}
EOF

###############################################
# permission.ts
###############################################

cat > "$ROOT/templates/module/permission.ts.tpl" <<'EOF'
export const permissions=[

    "{{name}}.view",

    "{{name}}.create",

    "{{name}}.update",

    "{{name}}.delete"

]
EOF

###############################################
# workspace.ts
###############################################

cat > "$ROOT/templates/module/workspace.ts.tpl" <<'EOF'
export const workspace={

    id:"default",

    modules:[

        "{{name}}"

    ]

}
EOF

###############################################
# route.ts
###############################################

cat > "$ROOT/templates/module/route.ts.tpl" <<'EOF'
export const route={

    path:"/{{name}}"

}
EOF

###############################################
# index.ts
###############################################

cat > "$ROOT/templates/module/index.ts.tpl" <<'EOF'
export * from "./module"

export * from "./navigation"

export * from "./permission"

export * from "./workspace"

export * from "./route"
EOF

echo ""
echo "✔ ERP Blueprint Installed"
echo ""