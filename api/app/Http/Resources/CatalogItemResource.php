<?php

namespace App\Http\Resources;

use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CatalogItemResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $cover = $this->resource->coverMedia;
        if ($cover !== null && ! $cover->matchesItem($this->resource)) {
            $cover = null;
        }

        return [
            'id' => $this->resource->id,
            'client_uuid' => $this->resource->client_uuid,
            'public_id' => $this->resource->publicId(),
            'type' => match (true) {
                $this->resource instanceof BoatTrip => 'boat-trips',
                $this->resource instanceof Trail => 'trails',
                $this->resource instanceof Craft => 'crafts',
                $this->resource instanceof Meal => 'meals',
                default => null,
            },
            'data' => [
                ...$this->operationalData(),
                'public_title' => $this->resource->public_title,
                'offer_description' => $this->resource->offer_description,
                'community' => $this->resource->locality?->displayName() ?? $this->resource->community,
                'locality_id' => $this->resource->locality_id,
                'location_version' => $this->resource->location_version,
                'price_unit' => $this->resource->price_unit,
                'presentation_version' => $this->resource->presentation_version,
                'cover_media_uuid' => $cover?->client_uuid,
                'cover_url' => $cover?->coverUrl($this->resource),
            ],
            'publication_state' => $this->resource->publication_state,
            'published_at' => $this->resource->published_at?->toISOString(),
            'version' => $this->resource->version,
            'updated_at' => $this->resource->updated_at?->toISOString(),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function operationalData(): array
    {
        return match (true) {
            $this->resource instanceof BoatTrip => [
                'boat_name' => $this->resource->boat_name,
                'origin' => $this->resource->origin,
                'destination' => $this->resource->destination,
                'departure_time' => $this->resource->departure_time,
                'max_capacity' => $this->resource->max_capacity,
                'current_booked' => $this->resource->current_booked,
                'price_per_seat' => $this->resource->price_per_seat,
            ],
            $this->resource instanceof Trail => [
                'name' => $this->resource->name,
                'level' => $this->resource->level,
                'duration' => $this->resource->duration,
                'gps_coordinates' => $this->resource->gps_coordinates,
                'max_people' => $this->resource->max_people,
                'price' => $this->resource->price,
            ],
            $this->resource instanceof Craft => [
                'name' => $this->resource->name,
                'raw_material' => $this->resource->raw_material,
                'quantity' => $this->resource->quantity,
                'price' => $this->resource->price,
                'photo_path' => $this->resource->photo_path,
            ],
            $this->resource instanceof Meal => [
                'meal_type' => $this->resource->meal_type,
                'dish_name' => $this->resource->dish_name,
                'time_window' => $this->resource->time_window,
                'max_portions' => $this->resource->max_portions,
                'reserved_portions' => $this->resource->reserved_portions,
                'price' => $this->resource->price,
            ],
            default => [],
        };
    }
}
