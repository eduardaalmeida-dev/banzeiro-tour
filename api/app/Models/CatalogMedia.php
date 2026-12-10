<?php

namespace App\Models;

use Database\Factories\CatalogMediaFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'user_id',
    'catalog_type',
    'catalog_client_uuid',
    'client_uuid',
    'disk',
    'path',
    'mime_type',
    'byte_size',
    'version',
])]
class CatalogMedia extends Model
{
    /** @use HasFactory<CatalogMediaFactory> */
    use HasFactory;

    protected function casts(): array
    {
        return [
            'byte_size' => 'integer',
            'version' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function coverUrl(?Model $item = null): string
    {
        $model = match ($this->catalog_type) {
            'boat-trips' => BoatTrip::class, 'trails' => Trail::class,
            'crafts' => Craft::class, 'meals' => Meal::class,
            default => throw new \LogicException('Categoria de mídia inválida.'),
        };
        $item ??= $model::query()->where('user_id', $this->user_id)
            ->where('client_uuid', $this->catalog_client_uuid)->firstOrFail();
        if (! $this->matchesItem($item)) {
            throw new \LogicException('A mídia não pertence à oferta.');
        }

        return route('experiences.cover', [
            'publicId' => $item->publicId(),
            'mediaUuid' => $this->client_uuid,
        ]);
    }

    public function matchesItem(Model $item): bool
    {
        return $this->user_id === $item->user_id
            && $this->catalog_client_uuid === $item->client_uuid
            && $this->catalog_type === str_replace('_', '-', $item->getTable());
    }
}
