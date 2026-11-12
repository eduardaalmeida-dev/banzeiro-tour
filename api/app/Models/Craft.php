<?php

namespace App\Models;

use Database\Factories\CraftFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'user_id',
    'client_uuid',
    'photo_path',
    'name',
    'raw_material',
    'quantity',
    'price',
    'publication_state',
    'published_at',
    'version',
])]
class Craft extends Model
{
    /** @use HasFactory<CraftFactory> */
    use HasFactory;

    protected function casts(): array
    {
        return [
            'price' => 'decimal:2',
            'published_at' => 'datetime',
            'quantity' => 'integer',
            'version' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
