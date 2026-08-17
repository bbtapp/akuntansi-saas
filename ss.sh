cd /workspaces/akuntansi-saas || exit 1

set -e

echo "=============================================="
echo " ERP GENERATOR — INSTALL"
echo "=============================================="

BACKUP=".patch-backups/ERP-GENERATOR-001"
mkdir -p "$BACKUP"

# =========================================================
# 1. VALIDASI PROJECT
# =========================================================

test -d backend || {
  echo "ERROR: folder backend tidak ditemukan"
  exit 1
}

test -f backend/artisan || {
  echo "ERROR: backend/artisan tidak ditemukan"
  exit 1
}

test -d frontend/src/modules || {
  echo "ERROR: frontend/src/modules tidak ditemukan"
  exit 1
}

echo "✓ Laravel backend ditemukan"
echo "✓ React frontend ditemukan"

# =========================================================
# 2. BACKUP
# =========================================================

if [ -f backend/app/Console/Commands/ErpMakeCommand.php ]; then
  cp backend/app/Console/Commands/ErpMakeCommand.php \
     "$BACKUP/ErpMakeCommand.php"
fi

if [ -f backend/routes/api.php ]; then
  cp backend/routes/api.php \
     "$BACKUP/api.php"
fi

mkdir -p backend/app/Console/Commands

# =========================================================
# 3. CREATE ARTISAN COMMAND
# =========================================================

cat > backend/app/Console/Commands/ErpMakeCommand.php <<'PHP'
<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Str;

class ErpMakeCommand extends Command
{
    protected $signature = 'erp:make
                            {name : Nama module, contoh Product}
                            {--force : Timpa file yang sudah ada}';

    protected $description = 'Generate ERP backend and frontend module';

    public function handle(): int
    {
        $name = Str::studly($this->argument('name'));
        $lower = Str::kebab($name);
        $plural = Str::plural($lower);

        $backend = base_path();
        $frontend = dirname($backend) . '/frontend';

        $this->info("Generating ERP module: {$name}");

        /*
        |--------------------------------------------------------------------------
        | Backend directories
        |--------------------------------------------------------------------------
        */

        $directories = [
            "app/Models",
            "app/Http/Controllers/Api",
            "app/Http/Requests",
            "app/Http/Resources",
            "app/Services",
            "app/Repositories",
            "app/Policies",
            "database/factories",
            "database/seeders",
            "database/migrations",
        ];

        foreach ($directories as $directory) {
            File::ensureDirectoryExists(
                $backend . '/' . $directory
            );
        }

        /*
        |--------------------------------------------------------------------------
        | Laravel artisan generators
        |--------------------------------------------------------------------------
        */

        $commands = [
            "make:model {$name} -m",
            "make:controller Api/{$name}Controller --api",
            "make:request {$name}StoreRequest",
            "make:request {$name}UpdateRequest",
            "make:resource {$name}Resource",
            "make:policy {$name}Policy --model={$name}",
            "make:factory {$name}Factory",
        ];

        foreach ($commands as $command) {
            $this->line("> php artisan {$command}");

            $exit = $this->call(
                Str::before($command, ' '),
                []
            );

            /*
             * Laravel's command helper above cannot reliably
             * preserve all arguments in every version, so
             * fall back to Symfony process through shell.
             */
            if ($exit !== 0) {
                $result = shell_exec(
                    'php artisan ' . $command . ' 2>&1'
                );

                if ($result) {
                    $this->line($result);
                }
            }
        }

        /*
        |--------------------------------------------------------------------------
        | Repository
        |--------------------------------------------------------------------------
        */

        $repository = <<<PHP
<?php

namespace App\Repositories;

use App\Models\\{$name};

class {$name}Repository
{
    public function all()
    {
        return {$name}::query()
            ->latest()
            ->paginate(25);
    }

    public function findOrFail(int|string \$id)
    {
        return {$name}::query()->findOrFail(\$id);
    }

    public function create(array \$data)
    {
        return {$name}::query()->create(\$data);
    }

    public function update({$name} \$model, array \$data)
    {
        \$model->update(\$data);

        return \$model->refresh();
    }

    public function delete({$name} \$model): void
    {
        \$model->delete();
    }
}
PHP;

        $this->write(
            "{$backend}/app/Repositories/{$name}Repository.php",
            $repository
        );

        /*
        |--------------------------------------------------------------------------
        | Service
        |--------------------------------------------------------------------------
        */

        $service = <<<PHP
<?php

namespace App\Services;

use App\Models\\{$name};
use App\Repositories\\{$name}Repository;

class {$name}Service
{
    public function __construct(
        protected {$name}Repository \$repository,
    ) {}

    public function all()
    {
        return \$this->repository->all();
    }

    public function findOrFail(int|string \$id)
    {
        return \$this->repository->findOrFail(\$id);
    }

    public function create(array \$data)
    {
        return \$this->repository->create(\$data);
    }

    public function update({$name} \$model, array \$data)
    {
        return \$this->repository->update(
            \$model,
            \$data
        );
    }

    public function delete({$name} \$model): void
    {
        \$this->repository->delete(\$model);
    }
}
PHP;

        $this->write(
            "{$backend}/app/Services/{$name}Service.php",
            $service
        );

        /*
        |--------------------------------------------------------------------------
        | Frontend
        |--------------------------------------------------------------------------
        */

        $module = "{$frontend}/src/modules/{$lower}";

        $frontendDirs = [
            "api",
            "components",
            "hooks",
            "pages",
            "services",
            "types",
        ];

        foreach ($frontendDirs as $directory) {
            File::ensureDirectoryExists(
                "{$module}/{$directory}"
            );
        }

        /*
        |--------------------------------------------------------------------------
        | Frontend Type
        |--------------------------------------------------------------------------
        */

        $type = <<<TS
export interface {$name} {
  id: number
  code: string
  name: string
  active: boolean
  created_at?: string
  updated_at?: string
}

export interface {$name}Input {
  code: string
  name: string
  active?: boolean
}
TS;

        $this->write(
            "{$module}/types/{$lower}.ts",
            $type
        );

        /*
        |--------------------------------------------------------------------------
        | Frontend API
        |--------------------------------------------------------------------------
        */

        $api = <<<TS
import type {
  {$name},
  {$name}Input,
} from "../types/{$lower}"

const API = "/api/{$plural}"

export async function get{$name}s(): Promise<{$name}[]> {
  const response = await fetch(API)

  if (!response.ok) {
    throw new Error("Failed to load {$name}")
  }

  return response.json()
}

export async function create{$name}(
  data: {$name}Input,
): Promise<{$name}> {
  const response = await fetch(API, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Accept": "application/json",
    },
    body: JSON.stringify(data),
  })

  if (!response.ok) {
    throw new Error("Failed to create {$name}")
  }

  return response.json()
}

export async function update{$name}(
  id: number,
  data: Partial<{$name}Input>,
): Promise<{$name}> {
  const response = await fetch(`\${API}/\${id}`, {
    method: "PUT",
    headers: {
      "Content-Type": "application/json",
      "Accept": "application/json",
    },
    body: JSON.stringify(data),
  })

  if (!response.ok) {
    throw new Error("Failed to update {$name}")
  }

  return response.json()
}

export async function delete{$name}(
  id: number,
): Promise<void> {
  const response = await fetch(`\${API}/\${id}`, {
    method: "DELETE",
    headers: {
      "Accept": "application/json",
    },
  })

  if (!response.ok) {
    throw new Error("Failed to delete {$name}")
  }
}
TS;

        $this->write(
            "{$module}/api/{$lower}.api.ts",
            $api
        );

        /*
        |--------------------------------------------------------------------------
        | React Hook
        |--------------------------------------------------------------------------
        */

        $hook = <<<TS
import {
  useEffect,
  useState,
} from "react"

import type { {$name} } from "../types/{$lower}"
import { get{$name}s } from "../api/{$lower}.api"

export function use{$name}s() {
  const [data, setData] = useState<{$name}[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<Error | null>(null)

  async function reload() {
    try {
      setLoading(true)
      setError(null)

      const result = await get{$name}s()

      setData(result)
    } catch (err) {
      setError(
        err instanceof Error
          ? err
          : new Error("Unknown error"),
      )
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void reload()
  }, [])

  return {
    data,
    loading,
    error,
    reload,
  }
}
TS;

        $this->write(
            "{$module}/hooks/use{$name}s.ts",
            $hook
        );

        /*
        |--------------------------------------------------------------------------
        | Basic Page
        |--------------------------------------------------------------------------
        */

        $page = <<<TSX
import { use{$name}s } from "../hooks/use{$name}s"

export function {$name}Page() {

  const {
    data,
    loading,
    error,
    reload,
  } = use{$name}s()

  return (
    <div className="space-y-6">

      <div className="flex items-center justify-between">

        <div>
          <h1 className="text-3xl font-bold">
            {$name}
          </h1>

          <p className="text-muted-foreground">
            {$name} Management
          </p>
        </div>

        <button
          type="button"
          onClick={() => void reload()}
          className="rounded-md border px-4 py-2"
        >
          Refresh
        </button>

      </div>

      {loading && (
        <div className="rounded-lg border p-6">
          Loading...
        </div>
      )}

      {error && (
        <div className="rounded-lg border border-red-300 p-6 text-red-600">
          {error.message}
        </div>
      )}

      {!loading && !error && (
        <div className="rounded-lg border bg-white">

          <div className="grid grid-cols-3 gap-4 border-b p-4 font-semibold">
            <span>ID</span>
            <span>Code</span>
            <span>Name</span>
          </div>

          {data.map((item) => (
            <div
              key={item.id}
              className="grid grid-cols-3 gap-4 border-b p-4"
            >
              <span>{item.id}</span>
              <span>{item.code}</span>
              <span>{item.name}</span>
            </div>
          ))}

          {data.length === 0 && (
            <div className="p-8 text-center text-muted-foreground">
              No {$name} data
            </div>
          )}

        </div>
      )}

    </div>
  )
}
TSX;

        $this->write(
            "{$module}/pages/{$name}Page.tsx",
            $page
        );

        /*
        |--------------------------------------------------------------------------
        | Finish
        |--------------------------------------------------------------------------
        */

        $this->newLine();

        $this->info("======================================");
        $this->info("ERP MODULE CREATED");
        $this->info("======================================");

        $this->line("Module : {$name}");
        $this->line("Slug   : {$lower}");
        $this->line("Table  : {$plural}");
        $this->line("Frontend: src/modules/{$lower}");

        return self::SUCCESS;
    }

    protected function write(
        string $path,
        string $content,
    ): void {
        if (File::exists($path) && !$this->option('force')) {
            $this->warn("Skip existing: {$path}");
            return;
        }

        File::ensureDirectoryExists(
            dirname($path)
        );

        File::put(
            $path,
            $content
        );

        $this->line("✓ {$path}");
    }
}
PHP

# =========================================================
# 4. REGISTER COMMAND
# =========================================================

mkdir -p backend/app/Providers

if [ -f backend/app/Console/Kernel.php ]; then

  cp backend/app/Console/Kernel.php \
     "$BACKUP/Kernel.php"

  python3 <<'PY'
from pathlib import Path

p = Path("backend/app/Console/Kernel.php")

if p.exists():
    text = p.read_text()

    if "ErpMakeCommand" not in text:

        if "protected $commands" in text:
            text = text.replace(
                "protected $commands = [",
                "protected $commands = [\n        \\App\\Console\\Commands\\ErpMakeCommand::class,"
            )
        else:
            text += """

    protected $commands = [
        \\App\\Console\\Commands\\ErpMakeCommand::class,
    ];
"""

        p.write_text(text)

PY

fi

# Laravel 11/12 biasanya auto-discover command di app/Console/Commands.
# Pastikan directory command tersedia.
mkdir -p backend/app/Console/Commands

# =========================================================
# 5. CLEAR CACHE
# =========================================================

cd backend

php artisan optimize:clear

# =========================================================
# 6. VERIFY
# =========================================================

echo
echo "=============================================="
echo " VERIFY ERP GENERATOR"
echo "=============================================="

php artisan list | grep -E "erp:make" || true

echo
echo "=============================================="
echo " INSTALL SELESAI"
echo "=============================================="

echo
echo "Contoh:"
echo
echo "  php artisan erp:make Menu"
echo "  php artisan erp:make Product"
echo "  php artisan erp:make Customer"
echo "  php artisan erp:make Supplier"
echo "  php artisan erp:make Warehouse"
echo