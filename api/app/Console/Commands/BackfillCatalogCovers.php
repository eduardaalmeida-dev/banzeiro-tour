<?php

namespace App\Console\Commands;

use App\Models\BoatTrip;
use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Throwable;

#[Signature('app:backfill-catalog-covers')]
#[Description('Migra capas gerenciadas para disco privado sem inventar associações de mídia.')]
class BackfillCatalogCovers extends Command
{
    /**
     * Execute the console command.
     */
    public function handle(): int
    {
        $failed = 0;
        CatalogMedia::query()->whereIn('disk', ['public', 'local'])->eachById(function (CatalogMedia $media) use (&$failed): void {
            try {
                $model = match ($media->catalog_type) {
                    'boat-trips' => BoatTrip::class, 'trails' => Trail::class,
                    'crafts' => Craft::class, 'meals' => Meal::class, default => null,
                };
                if ($model === null) {
                    return;
                }
                $item = $model::query()->where('user_id', $media->user_id)
                    ->where('client_uuid', $media->catalog_client_uuid)->first();
                if ($item === null) {
                    $this->warn("Mídia {$media->id}: oferta vinculada não encontrada.");
                    $failed++;

                    return;
                }
                $originalPath = $media->path;
                $source = Storage::disk('public');
                $target = Storage::disk('local');
                if ($media->disk === 'public') {
                    $currentCraft = $item instanceof Craft && $item->photo_path === $source->url($originalPath);
                    $single = CatalogMedia::query()->where('user_id', $media->user_id)
                        ->where('catalog_type', $media->catalog_type)->where('catalog_client_uuid', $media->catalog_client_uuid)->count() === 1;
                    $selected = $item->cover_media_id === $media->id || ($item->cover_media_id === null && ($currentCraft || (! $item instanceof Craft && $single)));
                    if (! $selected || ! $source->exists($originalPath)) {
                        $this->warn("Mídia {$media->id}: capa não resolvida ou arquivo ausente; original preservado.");
                        $failed++;

                        return;
                    }
                    $bytes = $source->get($originalPath);
                    if (! $target->put($originalPath, $bytes) || hash('sha256', $bytes) !== hash('sha256', $target->get($originalPath))) {
                        throw new \RuntimeException('Cópia não confirmada.');
                    }
                    DB::transaction(function () use ($media, $model): void {
                        $locked = $model::query()->where('user_id', $media->user_id)
                            ->where('client_uuid', $media->catalog_client_uuid)->lockForUpdate()->firstOrFail();
                        if ($locked->cover_media_id !== null && $locked->cover_media_id !== $media->id) {
                            throw new \RuntimeException('A capa foi trocada durante a migração.');
                        }
                        $media->update(['disk' => 'local']);
                        $locked->cover_media_id = $media->id;
                        $locked->version++;
                        if ($locked instanceof Craft) {
                            $locked->photo_path = $media->coverUrl($locked);
                        }
                        $locked->save();
                    });
                }
                // A committed copy can be retried if the process stopped before cleanup.
                if ($media->disk === 'local' && $target->exists($originalPath) && $source->exists($originalPath)
                    && ! CatalogMedia::query()->where('disk', 'public')->where('path', $originalPath)->exists()
                    && hash('sha256', $target->get($originalPath)) === hash('sha256', $source->get($originalPath))) {
                    $source->delete($originalPath);
                }
            } catch (Throwable $error) {
                $failed++;
                $this->warn("Mídia {$media->id}: migração não concluída; tente novamente.");
                report($error);
            }
        });
        $this->info('Migração de capas verificada. Pendências: '.$failed);

        return $failed > 0 ? self::FAILURE : self::SUCCESS;
    }
}
