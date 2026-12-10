<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;
use LogicException;

trait HasPublicCatalogIdentity
{
    public static function bootHasPublicCatalogIdentity(): void
    {
        static::creating(function (Model $item): void {
            $item->public_uuid = (string) Str::uuid();
        });
        static::updating(function (Model $item): void {
            if ($item->isDirty('public_uuid')) {
                throw new LogicException('A identidade pública de uma oferta não pode ser alterada.');
            }
        });
    }

    public function publicId(): string
    {
        return str_replace('_', '-', $this->getTable()).':'.$this->public_uuid;
    }
}
