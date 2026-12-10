<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        foreach (['boat_trips', 'trails', 'crafts', 'meals'] as $catalog) {
            Schema::table($catalog, function (Blueprint $table): void {
                $table->uuid('public_uuid')->nullable()->unique();
            });
            DB::table($catalog)->orderBy('id')->eachById(function (object $item) use ($catalog): void {
                DB::table($catalog)->where('id', $item->id)->whereNull('public_uuid')
                    ->update(['public_uuid' => (string) Str::uuid()]);
            });
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        foreach (['boat_trips', 'trails', 'crafts', 'meals'] as $catalog) {
            Schema::table($catalog, function (Blueprint $table): void {
                $table->dropUnique(['public_uuid']);
                $table->dropColumn('public_uuid');
            });
        }
    }
};
