<?php

namespace App\Models;

use Database\Factories\BoatTripFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'user_id',
    'client_uuid',
    'public_title',
    'offer_description',
    'community',
    'locality_id',
    'location_version',
    'price_unit',
    'presentation_version',
    'cover_media_id',
    'boat_name',
    'origin',
    'destination',
    'departure_time',
    'max_capacity',
    'current_booked',
    'price_per_seat',
    'publication_state',
    'published_at',
    'version',
])]
class BoatTrip extends Model
{
    /** @use HasFactory<BoatTripFactory> */
    use HasFactory;

    use HasPublicCatalogIdentity;

    protected function casts(): array
    {
        return [
            'presentation_version' => 'integer',
            'current_booked' => 'integer',
            'max_capacity' => 'integer',
            'price_per_seat' => 'decimal:2',
            'published_at' => 'datetime',
            'version' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function coverMedia(): BelongsTo
    {
        return $this->belongsTo(CatalogMedia::class, 'cover_media_id');
    }

    public function locality(): BelongsTo
    {
        return $this->belongsTo(Locality::class);
    }
}
