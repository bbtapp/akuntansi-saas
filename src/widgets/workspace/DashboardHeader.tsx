export function DashboardHeader() {
  return (
    <div className="mb-6 flex items-center justify-between">
      <div>
        <h1 className="text-3xl font-bold">Dashboard</h1>
        <p className="text-sm text-gray-500">
          Welcome back, Administrator
        </p>
      </div>

      <button className="rounded-lg bg-blue-600 px-4 py-2 text-white hover:bg-blue-700">
        + New
      </button>
    </div>
  )
}
