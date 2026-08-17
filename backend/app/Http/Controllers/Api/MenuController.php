<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Menu;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MenuController extends Controller
{
    public function index(): JsonResponse
    {
        $menus = Menu::query()
            ->orderBy('parent_id')
            ->orderBy('sort_order')
            ->get();

        return response()->json([
            'data' => $menus,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'parent_id' => ['nullable', 'integer'],
            'company_id' => ['nullable', 'integer'],
            'workspace_id' => ['nullable', 'integer'],
            'code' => ['required', 'string', 'max:100'],
            'title' => ['required', 'string', 'max:200'],
            'path' => ['nullable', 'string', 'max:500'],
            'route' => ['nullable', 'string', 'max:500'],
            'component' => ['nullable', 'string', 'max:500'],
            'icon' => ['nullable', 'string', 'max:100'],
            'module' => ['nullable', 'string', 'max:100'],
            'permission_code' => ['nullable', 'string', 'max:150'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
            'level' => ['nullable', 'integer', 'min:0'],
            'visible' => ['nullable', 'boolean'],
            'enabled' => ['nullable', 'boolean'],
            'metadata' => ['nullable', 'array'],
        ]);

        $menu = Menu::create($data);

        return response()->json([
            'data' => $menu,
        ], 201);
    }

    public function show(Menu $menu): JsonResponse
    {
        return response()->json([
            'data' => $menu,
        ]);
    }

    public function update(
        Request $request,
        Menu $menu,
    ): JsonResponse {
        $data = $request->validate([
            'parent_id' => ['nullable', 'integer'],
            'company_id' => ['nullable', 'integer'],
            'workspace_id' => ['nullable', 'integer'],
            'code' => ['sometimes', 'required', 'string', 'max:100'],
            'title' => ['sometimes', 'required', 'string', 'max:200'],
            'path' => ['nullable', 'string', 'max:500'],
            'route' => ['nullable', 'string', 'max:500'],
            'component' => ['nullable', 'string', 'max:500'],
            'icon' => ['nullable', 'string', 'max:100'],
            'module' => ['nullable', 'string', 'max:100'],
            'permission_code' => ['nullable', 'string', 'max:150'],
            'sort_order' => ['nullable', 'integer', 'min:0'],
            'level' => ['nullable', 'integer', 'min:0'],
            'visible' => ['nullable', 'boolean'],
            'enabled' => ['nullable', 'boolean'],
            'metadata' => ['nullable', 'array'],
        ]);

        $menu->update($data);

        return response()->json([
            'data' => $menu->refresh(),
        ]);
    }

    public function destroy(Menu $menu): JsonResponse
    {
        DB::transaction(function () use ($menu) {
            Menu::query()
                ->where('parent_id', $menu->id)
                ->update([
                    'parent_id' => $menu->parent_id,
                ]);

            $menu->delete();
        });

        return response()->json([
            'message' => 'Menu deleted.',
        ]);
    }
}
