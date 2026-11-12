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

    protected function casts(): array
    {
        return [
            'max_people' => 'integer',
            'published_at' => 'datetime',
            'version' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
