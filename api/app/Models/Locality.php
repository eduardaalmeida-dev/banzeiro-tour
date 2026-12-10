<?php

namespace App\Models;

use Database\Factories\LocalityFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Validation\ValidationException;

#[Fillable(['id', 'name', 'kind', 'state', 'parent_id', 'active', 'catalog_version', 'researched_on', 'sources', 'territory'])]
class Locality extends Model
{
    /** @use HasFactory<LocalityFactory> */
    use HasFactory;

    public $incrementing = false;

    protected $keyType = 'string';

    protected function casts(): array
    {
        return ['active' => 'boolean', 'catalog_version' => 'integer', 'sources' => 'array', 'researched_on' => 'date:Y-m-d'];
    }

    protected static function booted(): void
    {
        static::saving(function (Locality $locality): void {
            $parent = $locality->parent_id === null ? null : self::find($locality->parent_id);
            if ($locality->state !== 'AM'
                || ! in_array($locality->kind, ['municipality', 'community'], true)
                || ($locality->kind === 'municipality' && $locality->parent_id !== null)
                || ($locality->kind === 'community' && ($parent?->kind !== 'municipality' || $parent->state !== 'AM'))
                || ($locality->exists && $locality->isDirty('id'))
                || ($locality->exists && $locality->isDirty('kind') && self::where('parent_id', $locality->getOriginal('id'))->exists())) {
                throw ValidationException::withMessages(['locality' => ['Localidade ou hierarquia inválida.']]);
            }
        });
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(self::class, 'parent_id');
    }

    public function displayName(): string
    {
        return $this->kind === 'municipality'
            ? "{$this->name}, AM"
            : "{$this->name} — {$this->parent->name}, AM";
    }
}
