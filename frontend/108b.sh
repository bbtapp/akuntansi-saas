#!/usr/bin/env bash
set -e

cd /workspaces/akuntansi-saas/frontend || exit 1

FILE="src/widgets/workspace-switcher/workspace-switcher.tsx"
BACKUP=".patch-backups/PATCH001.08B"

mkdir -p "$BACKUP"
cp "$FILE" "$BACKUP/workspace-switcher.tsx.bak"

cat > "$FILE" <<'EOF'
import {
  useWorkspace,
} from "@/shared/workspace"

export function WorkspaceSwitcher() {

  const {
    workspaces,
    activeWorkspace,
    selectWorkspace,
  } = useWorkspace()

  return (

    <div className="flex flex-col">

      <span className="block text-[11px] leading-4 text-muted-foreground">
        Workspace
      </span>

      <select

        value={
          activeWorkspace?.id ?? ""
        }

        onChange={(event)=>
          selectWorkspace(
            event.target.value,
          )
        }

        className="h-8 max-w-44 rounded-md border border-border bg-background px-2 text-sm font-medium text-foreground"

      >

        {workspaces.map((workspace)=>(

          <option

            key={workspace.id}

            value={workspace.id}

            disabled={!workspace.enabled}

          >

            {workspace.name}

          </option>

        ))}

      </select>

    </div>

  )

}
EOF

echo
echo "[TypeScript]"
npx tsc --noEmit

echo
echo "[Build]"
npm run build

echo
echo "========================================"
echo " PATCH001.08B SUCCESS"
echo "========================================"

