<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AuthenticatedProfileResource extends JsonResource
{
    /**
     * Transform the resource into an array.
     *
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $providerProfile = $this->resource->providerProfile;
        $touristProfile = $this->resource->touristProfile;

        return [
            'id' => $this->resource->id,
            'name' => $this->resource->name,
            'email' => $this->resource->email,
            'profile_type' => $this->resource->profile_type,
            'verified' => $providerProfile?->verified,
            'service_description' => $providerProfile?->service_description,
            'travel_preferences' => $touristProfile?->travel_preferences,
        ];
    }
}
