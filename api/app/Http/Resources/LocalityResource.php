<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class LocalityResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->resource->id,
            'name' => $this->resource->name,
            'kind' => $this->resource->kind,
            'state' => $this->resource->state,
            'parent_id' => $this->resource->parent_id,
            'municipality_id' => $this->resource->parent_id ?? $this->resource->id,
            'municipality_name' => $this->resource->parent?->name ?? $this->resource->name,
            'display_name' => $this->resource->displayName(),
            'active' => $this->resource->active,
            'catalog_version' => $this->resource->catalog_version,
            'researched_on' => $this->resource->researched_on->format('Y-m-d'),
            'sources' => $this->resource->sources,
            'territory' => $this->resource->territory,
        ];
    }
}
