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
}
