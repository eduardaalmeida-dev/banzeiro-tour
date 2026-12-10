<?php

namespace App\Models;

use Database\Factories\MealFactory;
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
    'meal_type',
    'dish_name',
    'time_window',
    'max_portions',
    'reserved_portions',
    'price',
    'publication_state',
    'published_at',
    'version',
])]
class Meal extends Model
{
    /** @use HasFactory<MealFactory> */
    use HasFactory;

    use HasPublicCatalogIdentity;

    protected function casts(): array
    {
        return [
            'presentation_version' => 'integer',
            'max_portions' => 'integer',
            'price' => 'decimal:2',
            'published_at' => 'datetime',
            'reserved_portions' => 'integer',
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
