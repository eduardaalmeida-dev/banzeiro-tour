<?php

namespace App\Console\Commands;

use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Locality;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

#[Signature('app:backfill-catalog-localities {--write : Confirma os vínculos inequívocos; sem esta opção somente relata}')]
#[Description('Vincula textos qualificados ao cadastro de localidades, preservando pendências ambíguas.')]
class BackfillCatalogLocalities extends Command
{
    /**
     * Execute the console command.
     */
    public function handle(): int
    {
        $localities = Locality::with('parent')->where('active', true)->get();
        $matches = $localities->groupBy(fn (Locality $locality): string => Str::lower(Str::ascii(Str::squish($locality->displayName()))));
        $linked = 0;
        $pending = 0;
        foreach ([BoatTrip::class, Trail::class, Craft::class, Meal::class] as $model) {
            $model::whereNull('locality_id')->chunkById(100, function ($items) use ($model, $matches, &$linked, &$pending): void {
                foreach ($items as $item) {
                    $candidates = $matches->get(Str::lower(Str::ascii(Str::squish($item->community ?? ''))));
                    if ($candidates === null || $candidates->count() !== 1) {
                        $pending++;

                        continue;
                    }
                    $locality = $candidates->first();
                    $this->line("{$item->getTable()}:{$item->id} -> {$locality->id}");
                    if ($this->option('write')) {
                        DB::transaction(function () use ($model, $item, $locality): void {
                            $current = $model::lockForUpdate()->findOrFail($item->id);
                            if ($current->locality_id === null && $current->community === $item->community) {
                                $current->fill(['locality_id' => $locality->id, 'location_version' => 1, 'community' => $locality->displayName(), 'version' => $current->version + 1])->save();
                            }
                        });
                    }
                    $linked++;
                }
            });
        }
        $this->info(($this->option('write') ? 'Aplicado' : 'Simulação').": {$linked} vínculos inequívocos; {$pending} pendentes.");

        return self::SUCCESS;
    }
}
