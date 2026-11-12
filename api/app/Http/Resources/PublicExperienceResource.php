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
