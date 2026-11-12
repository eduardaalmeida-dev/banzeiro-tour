<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PublicExperienceResource;
use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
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
            'cursor' => ['nullable', 'integer', 'min:0'],
            'per_page' => ['nullable', 'integer', 'between:1,50'],
        ]);
        $items = $this->experiences();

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
            ->map(fn (BoatTrip $trip): array => [
                'id' => "boat-trips:{$trip->client_uuid}",
                'category' => 'boats',
                'title' => "{$trip->origin} → {$trip->destination}",
                'provider_name' => $trip->user->name,
                'description' => $trip->user->providerProfile?->service_description ?? $trip->boat_name,
                'price' => (float) $trip->price_per_seat,
                'price_unit' => 'por participante',
                'availability' => "{$trip->current_booked}/{$trip->max_capacity} vagas",
                'image_url' => null,
                'updated_at' => $trip->updated_at->toISOString(),
            ]);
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
            ->map(fn (Trail $trail): array => [
                'id' => "trails:{$trail->client_uuid}",
                'category' => 'trails',
                'title' => $trail->name,
                'provider_name' => $trail->user->name,
                'description' => $trail->user->providerProfile?->service_description,
                'price' => null,
                'price_unit' => 'por pessoa',
                'availability' => "até {$trail->max_people} pessoas",
                'image_url' => null,
                'updated_at' => $trail->updated_at->toISOString(),
            ]);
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
            ->map(fn (Craft $craft): array => [
                'id' => "crafts:{$craft->client_uuid}",
                'category' => 'crafts',
                'title' => $craft->name,
                'provider_name' => $craft->user->name,
                'description' => $craft->raw_material,
                'price' => (float) $craft->price,
                'price_unit' => 'peça',
                'availability' => "{$craft->quantity} em estoque",
                'image_url' => $craft->photo_path,
                'updated_at' => $craft->updated_at->toISOString(),
            ]);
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
            ->map(fn (Meal $meal): array => [
                'id' => "meals:{$meal->client_uuid}",
                'category' => 'food',
                'title' => $meal->dish_name,
                'provider_name' => $meal->user->name,
                'description' => $meal->meal_type,
                'price' => (float) $meal->price,
                'price_unit' => 'refeição',
                'availability' => "{$meal->reserved_portions}/{$meal->max_portions} porções reservadas",
                'image_url' => null,
                'updated_at' => $meal->updated_at->toISOString(),
            ]);
    }

    /**
     * @return array<int, string>
     */
    private function providerRelations(): array
    {
        return ['user:id,name', 'user.providerProfile:user_id,service_description,verified'];
    }
}
