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
        foreach (['boat_trips', 'trails', 'crafts', 'meals'] as $catalog) {
            Schema::table($catalog, function (Blueprint $table): void {
                $table->string('public_title')->nullable();
                $table->text('offer_description')->nullable();
                $table->string('community')->nullable();
                $table->string('price_unit', 20)->nullable();
                $table->unsignedSmallInteger('presentation_version')->nullable();
                $table->foreignId('cover_media_id')->nullable()->constrained('catalog_media')->nullOnDelete();
            });
        }
        Schema::table('trails', function (Blueprint $table): void {
            $table->decimal('price', 10, 2)->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        foreach (['boat_trips', 'trails', 'crafts', 'meals'] as $catalog) {
            Schema::table($catalog, function (Blueprint $table): void {
                $table->dropConstrainedForeignId('cover_media_id');
                $table->dropColumn(['public_title', 'offer_description', 'community', 'price_unit', 'presentation_version']);
            });
        }
        Schema::table('trails', function (Blueprint $table): void {
            $table->dropColumn('price');
        });
    }
};
