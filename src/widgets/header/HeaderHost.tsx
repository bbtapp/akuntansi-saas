export function HeaderHost() {
  return (
    <header className="flex h-16 items-center justify-between border-b bg-white px-6">
      <div className="flex items-center gap-3">
        <div className="h-9 w-9 rounded-lg bg-blue-600"></div>

        <div>
          <h1 className="text-lg font-semibold">
            ERP Studio
          </h1>

          <p className="text-xs text-gray-500">
            Workspace : Default
          </p>
        </div>
      </div>

      <div className="flex items-center gap-4">

        <input
          placeholder="Search..."
          className="w-72 rounded-lg border px-3 py-2 text-sm"
        />

        <div className="rounded-lg border px-4 py-2 text-sm">
          Administrator
        </div>

      </div>
    </header>
  )
}
