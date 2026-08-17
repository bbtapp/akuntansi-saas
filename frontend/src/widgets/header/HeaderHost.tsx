export function HeaderHost() {
  return (
    <header className="sticky top-0 z-40 flex h-16 items-center justify-between border-b border-slate-200 bg-white/90 px-8 backdrop-blur-md">
      <div className="flex items-center gap-3">
        <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-blue-600 to-indigo-600 text-sm font-bold text-white shadow-md"></div>

        <div>
          <h1 className="text-lg font-semibold">
            ERP Studio
          </h1>

          <p className="text-xs text-gray-500">
            Enterprise Platform
          </p>
        </div>
      </div>

      <div className="flex items-center gap-4">

        <button className="flex h-10 w-10 items-center justify-center rounded-xl border border-slate-200 bg-white transition hover:bg-slate-100">
          🔔
        </button>

        <button className="flex h-10 w-10 items-center justify-center rounded-xl border border-slate-200 bg-white transition hover:bg-slate-100">
          ⚙️
        </button>

        <input
          placeholder="Search menu, workspace, customer, invoice..."
          className="w-[460px] rounded-xl border border-slate-300 bg-slate-50 px-4 py-2 text-sm shadow-inner transition-all duration-200 focus:border-blue-600 focus:bg-white focus:outline-none focus:ring-2 focus:ring-blue-100"
        />

        <div className="rounded-xl border border-slate-300 bg-white px-4 py-2 text-sm font-medium shadow-sm">
          Administrator • Super Admin
        </div>

      </div>
    </header>
  )
}
