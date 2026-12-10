<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PublicExperienceResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => data_get($this->resource, 'id'),
            'identity_version' => 2,
            'legacy_id' => data_get($this->resource, 'legacy_id'),
            'projection_schema_version' => data_get($this->resource, 'projection_schema_version'),
            'community' => data_get($this->resource, 'community'),
            'locality_id' => data_get($this->resource, 'locality_id'),
            'locality_name' => data_get($this->resource, 'locality_name'),
            'municipality_id' => data_get($this->resource, 'municipality_id'),
            'municipality_name' => data_get($this->resource, 'municipality_name'),
            'locality_catalog_version' => data_get($this->resource, 'locality_catalog_version'),
            'provider_role' => data_get($this->resource, 'provider_role'),
            'provider_verified' => data_get($this->resource, 'provider_verified'),
            'details' => data_get($this->resource, 'details', []),
            'image_revision' => data_get($this->resource, 'image_revision'),
            'category' => data_get($this->resource, 'category'),
            'title' => data_get($this->resource, 'title'),
            'provider_name' => data_get($this->resource, 'provider_name'),
            'description' => data_get($this->resource, 'description'),
            'price' => data_get($this->resource, 'price'),
            'price_unit' => data_get($this->resource, 'price_unit'),
            'availability' => data_get($this->resource, 'availability'),
            'image_url' => data_get($this->resource, 'image_url'),
            'updated_at' => data_get($this->resource, 'updated_at'),
        ];
    }
}
