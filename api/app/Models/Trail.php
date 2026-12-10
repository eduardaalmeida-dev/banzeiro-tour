<?php

namespace App\Models;

use Database\Factories\TrailFactory;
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
    'price',
    'name',
    'level',
    'duration',
    'gps_coordinates',
    'max_people',
    'publication_state',
    'published_at',
    'version',
])]
class Trail extends Model
{
    /** @use HasFactory<TrailFactory> */
    use HasFactory;

    use HasPublicCatalogIdentity;

    protected function casts(): array
    {
        return [
            'presentation_version' => 'integer',
            'price' => 'decimal:2',
            'max_people' => 'integer',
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
