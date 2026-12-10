<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('catalog_tables', function (Blueprint $table) {
            foreach (['boat_trips', 'trails', 'crafts', 'meals'] as $catalog) {
                Schema::table($catalog, function (Blueprint $table): void {
                    $table->string('locality_id', 120)->nullable()->index();
                    $table->foreign('locality_id')->references('id')->on('localities')->restrictOnDelete();
                    $table->unsignedSmallInteger('location_version')->nullable();
                });
            }
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('catalog_tables', function (Blueprint $table) {
            foreach (['boat_trips', 'trails', 'crafts', 'meals'] as $catalog) {
                Schema::table($catalog, function (Blueprint $table): void {
                    $table->dropForeign(['locality_id']);
                    $table->dropIndex(['locality_id']);
                    $table->dropColumn(['locality_id', 'location_version']);
                });
            }
        });
    }
};
