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

    protected function casts(): array
    {
        return [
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
}
