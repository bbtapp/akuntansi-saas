const workspaces = [
  "PT BTA APP",
  "PT MAJU JAYA",
  "CV MAKMUR",
]

export function WorkspaceSwitcher() {
  return (
    <div className="flex flex-col">
      <span className="text-xs text-muted-foreground">
        Workspace
      </span>

      <select className="rounded-md border bg-background px-2 py-1 text-sm font-medium">
        {workspaces.map((workspace) => (
          <option
            key={workspace}
            value={workspace}
          >
            {workspace}
          </option>
        ))}
      </select>
    </div>
  )
}