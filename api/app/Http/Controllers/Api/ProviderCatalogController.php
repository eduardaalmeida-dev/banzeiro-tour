<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UpsertCatalogItemRequest;
use App\Http\Resources\CatalogItemResource;
use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Locality;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Arr;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\ValidationException;

class ProviderCatalogController extends Controller
{
    /**
     * @var array<string, array{model: class-string<Model>}>
     */
    private const CATALOGS = [
        'boat-trips' => ['model' => BoatTrip::class],
        'trails' => ['model' => Trail::class],
        'crafts' => ['model' => Craft::class],
        'meals' => ['model' => Meal::class],
    ];

    public function index(Request $request, string $type): JsonResponse
    {
        $catalog = $this->catalog($type);
        Gate::forUser($request->user())->authorize('viewAny', $catalog['model']);
        $validated = $request->validate([
            'cursor' => ['nullable', 'integer', 'min:0'],
            'per_page' => ['nullable', 'integer', 'between:1,50'],
        ]);
        $offset = $validated['cursor'] ?? 0;
        $perPage = $validated['per_page'] ?? 20;
        $items = $catalog['model']::query()
            ->with(['coverMedia', 'locality.parent'])
            ->where('user_id', $request->user()->id)
            ->latest('updated_at')
            ->skip($offset)
            ->take($perPage + 1)
            ->get();
        $hasNextPage = $items->count() > $perPage;
        $page = $items->take($perPage)->values();

        return response()->json([
            'data' => CatalogItemResource::collection($page)->resolve($request),
            'next_cursor' => $hasNextPage ? (string) ($offset + $perPage) : null,
        ]);
    }

    public function store(UpsertCatalogItemRequest $request, string $type): JsonResponse
    {
        $catalog = $this->catalog($type);
        Gate::forUser($request->user())->authorize('create', $catalog['model']);

        $payload = $this->payload($request->validated());
        $item = $catalog['model']::query()->firstOrCreate(
            [
                'user_id' => $request->user()->id,
                'client_uuid' => $payload['client_uuid'],
            ],
            $this->creationValues($type, $payload),
        );

        return (new CatalogItemResource($item))
            ->response()
            ->setStatusCode($item->wasRecentlyCreated ? 201 : 200);
    }

    public function update(
        UpsertCatalogItemRequest $request,
        string $type,
        string $clientUuid,
    ): JsonResponse {
        $catalog = $this->catalog($type);
        $payload = $this->payload($request->validated());

        if ($payload['client_uuid'] !== $clientUuid) {
            throw ValidationException::withMessages([
                'client_uuid' => ['O UUID do corpo deve corresponder ao recurso da rota.'],
            ]);
        }

        return DB::transaction(function () use ($catalog, $request, $clientUuid, $payload): JsonResponse {
            $item = $catalog['model']::query()
                ->where('user_id', $request->user()->id)
                ->where('client_uuid', $clientUuid)
                ->lockForUpdate()
                ->firstOrFail();
            Gate::forUser($request->user())->authorize('update', $item);

            if ($item->version !== $payload['version']) {
                return response()->json([
                    'message' => 'O item foi alterado em outro dispositivo.',
                    'current' => (new CatalogItemResource($item))->resolve($request),
                ], 409);
            }

            if ($item->locality_id !== null && ! array_key_exists('locality_id', $payload)) {
                $payload['community'] = $item->locality->displayName();
            }
            $item->fill(Arr::except($payload, ['version']));
            $item->version++;

            if ($item->publication_state === 'published' && $item->published_at === null) {
                $item->published_at = now();
            }

            $item->save();

            return (new CatalogItemResource($item->refresh()))->response();
        });
    }

    /**
     * @return array{model: class-string<Model>}
     */
    private function catalog(string $type): array
    {
        return self::CATALOGS[$type] ?? abort(404);
    }

    /**
     * @param  array<string, mixed>  $validated
     * @return array<string, mixed>
     */
    private function payload(array $validated): array
    {
        if (isset($validated['locality_id'])) {
            $validated['community'] = Locality::findOrFail($validated['locality_id'])->displayName();
        }

        return $validated;
    }

    /**
     * @param  array<string, mixed>  $payload
     * @return array<string, mixed>
     */
    private function creationValues(string $type, array $payload): array
    {
        return [
            ...$payload,
            'current_booked' => $type === 'boat-trips'
                ? ($payload['current_booked'] ?? 0)
                : null,
            'reserved_portions' => $type === 'meals'
                ? ($payload['reserved_portions'] ?? 0)
                : null,
            'publication_state' => $payload['publication_state'] ?? 'published',
            'published_at' => now(),
            'version' => 1,
        ];
    }
}
