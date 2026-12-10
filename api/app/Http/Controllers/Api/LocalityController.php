<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\LocalityResource;
use App\Models\Locality;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class LocalityController extends Controller
{
    /**
     * Handle the incoming request.
     */
    public function __invoke(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'query' => ['nullable', 'string', 'max:255'],
            'municipality_id' => ['nullable', Rule::exists('localities', 'id')->where('kind', 'municipality')],
        ]);
        $all = Locality::with('parent')->orderBy('name')->get();
        $query = Str::lower(Str::ascii(trim($validated['query'] ?? '')));
        $municipality = $validated['municipality_id'] ?? null;
        $items = $all->filter(fn (Locality $item): bool => ($municipality === null || $item->id === $municipality || $item->parent_id === $municipality)
            && ($query === '' || str_contains(Str::lower(Str::ascii($item->displayName())), $query))
        )->values();

        return response()->json([
            'version' => $all->max('catalog_version') ?? 1,
            'researched_on' => $all->max('researched_on')?->format('Y-m-d'),
            'data' => LocalityResource::collection($items)->resolve($request),
        ]);
    }
}
