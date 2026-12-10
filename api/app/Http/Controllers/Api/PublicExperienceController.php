<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PublicExperienceResource;
use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Locality;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Validation\Rule;

class PublicExperienceController extends Controller
{
    /**
     * Handle the incoming request.
     */
    public function __invoke(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'category' => ['nullable', Rule::in(['boats', 'trails', 'crafts', 'food'])],
            'query' => ['nullable', 'string', 'max:255'],
            'locality_id' => ['nullable', 'string', Rule::exists('localities', 'id')],
            'cursor' => ['nullable', 'integer', 'min:0'],
            'per_page' => ['nullable', 'integer', 'between:1,50'],
        ]);
        $items = $this->experiences();

        if (isset($validated['locality_id'])) {
            $locality = Locality::findOrFail($validated['locality_id']);
            $items = $items->filter(fn (array $item): bool => $item['locality_id'] === $locality->id
                || ($locality->kind === 'municipality' && $item['municipality_id'] === $locality->id))->values();
        }

        if (isset($validated['category'])) {
            $items = $items->where('category', $validated['category'])->values();
        }

        if (isset($validated['query'])) {
            $query = mb_strtolower($validated['query']);
            $items = $items->filter(
                fn (array $item): bool => str_contains(mb_strtolower($item['title']), $query)
                    || str_contains(mb_strtolower($item['provider_name']), $query),
            )->values();
        }

        $offset = $validated['cursor'] ?? 0;
        $perPage = $validated['per_page'] ?? 20;
        $page = $items->slice($offset, $perPage)->values();
        $nextCursor = $offset + $page->count() < $items->count()
            ? (string) ($offset + $page->count())
            : null;

        return response()->json([
            'data' => PublicExperienceResource::collection($page)->resolve($request),
            'next_cursor' => $nextCursor,
        ]);
    }

    /**
     * @return Collection<int, array<string, mixed>>
     */
    private function experiences(): Collection
    {
        return collect([
            $this->boatTrips(),
            $this->trails(),
            $this->crafts(),
            $this->meals(),
        ])->collapse()->sortByDesc('updated_at')->values();
    }

    /**
     * @return Collection<int, array<string, mixed>>
     */
    private function boatTrips(): Collection
    {
        return BoatTrip::query()->with($this->providerRelations())
            ->where('publication_state', 'published')
            ->whereHas('user.providerProfile', fn ($query) => $query->where('verified', true))
            ->get()
            ->map(fn (BoatTrip $trip): array => $this->publicData(
                $trip, 'boats', "{$trip->origin} → {$trip->destination}", (float) $trip->price_per_seat,
                'por assento', "{$trip->current_booked}/{$trip->max_capacity} vagas",
                ['boat_name', 'origin', 'destination', 'departure_time', 'max_capacity'],
            ));
    }

    /**
     * @return Collection<int, array<string, mixed>>
     */
    private function trails(): Collection
    {
        return Trail::query()->with($this->providerRelations())
            ->where('publication_state', 'published')
            ->whereHas('user.providerProfile', fn ($query) => $query->where('verified', true))
            ->get()
            ->map(fn (Trail $trail): array => $this->publicData(
                $trail, 'trails', $trail->name, $trail->price === null ? null : (float) $trail->price,
                'por pessoa', "até {$trail->max_people} pessoas", ['name', 'level', 'duration', 'max_people'],
            ));
    }

    /**
     * @return Collection<int, array<string, mixed>>
     */
    private function crafts(): Collection
    {
        return Craft::query()->with($this->providerRelations())
            ->where('publication_state', 'published')
            ->whereHas('user.providerProfile', fn ($query) => $query->where('verified', true))
            ->get()
            ->map(fn (Craft $craft): array => $this->publicData(
                $craft, 'crafts', $craft->name, (float) $craft->price,
                'por peça', "{$craft->quantity} em estoque", ['name', 'raw_material', 'quantity'],
            ));
    }

    /**
     * @return Collection<int, array<string, mixed>>
     */
    private function meals(): Collection
    {
        return Meal::query()->with($this->providerRelations())
            ->where('publication_state', 'published')
            ->whereHas('user.providerProfile', fn ($query) => $query->where('verified', true))
            ->get()
            ->map(fn (Meal $meal): array => $this->publicData(
                $meal, 'food', $meal->dish_name, (float) $meal->price,
                'por porção', "{$meal->reserved_portions}/{$meal->max_portions} porções reservadas",
                ['meal_type', 'dish_name', 'time_window', 'max_portions'],
            ));
    }

    /** @param array<int, string> $detailKeys
     * @return array<string, mixed>
     */
    private function publicData(Model $item, string $category, string $fallbackTitle, ?float $price, string $unit, string $availability, array $detailKeys): array
    {
        $media = $item->coverMedia;
        if ($media !== null && ! $media->matchesItem($item)) {
            $media = null;
        }
        $updatedAt = $item->updated_at;
        foreach ([$item->user->updated_at, $item->user->providerProfile?->updated_at, $media?->updated_at, $item->locality?->updated_at, $item->locality?->parent?->updated_at] as $candidate) {
            if ($candidate !== null && ($updatedAt === null || $candidate->greaterThan($updatedAt))) {
                $updatedAt = $candidate;
            }
        }

        return [
            'id' => $item->publicId(), 'legacy_id' => str_replace('_', '-', $item->getTable()).':'.$item->client_uuid,
            'category' => $category, 'projection_schema_version' => 2,
            'locality_id' => $item->locality_id,
            'locality_name' => $item->locality?->name,
            'municipality_id' => $item->locality?->parent_id ?? $item->locality_id,
            'municipality_name' => $item->locality?->parent?->name ?? $item->locality?->name,
            'locality_catalog_version' => $item->locality?->catalog_version,
            'title' => $item->public_title ?: ($fallbackTitle ?: 'Oferta sem título'),
            'provider_name' => $item->user->name, 'provider_role' => $item->user->profile_type,
            'provider_verified' => (bool) $item->user->providerProfile?->verified,
            'description' => $item->offer_description, 'community' => $item->locality?->displayName() ?? $item->community,
            'price' => $price, 'price_unit' => $unit, 'availability' => $availability,
            'image_url' => $media?->coverUrl($item), 'image_revision' => $media?->client_uuid,
            'details' => $item->only($detailKeys), 'updated_at' => $updatedAt?->toISOString(),
        ];
    }

    /**
     * @return array<int, string>
     */
    private function providerRelations(): array
    {
        return ['coverMedia', 'locality.parent', 'user:id,name,profile_type,updated_at', 'user.providerProfile:id,user_id,verified,updated_at'];
    }
}
