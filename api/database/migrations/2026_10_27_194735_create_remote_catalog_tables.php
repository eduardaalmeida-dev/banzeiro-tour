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
        Schema::create('boat_trips', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('client_uuid');
            $table->string('boat_name');
            $table->string('origin');
            $table->string('destination');
            $table->string('departure_time', 5);
            $table->unsignedInteger('max_capacity');
            $table->unsignedInteger('current_booked')->default(0);
            $table->decimal('price_per_seat', 10, 2);
            $table->string('publication_state')->default('published');
            $table->timestamp('published_at')->nullable();
            $table->unsignedBigInteger('version')->default(1);
            $table->timestamps();
            $table->unique(['user_id', 'client_uuid']);
        });

        Schema::create('trails', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('client_uuid');
            $table->string('name');
            $table->string('level');
            $table->string('duration');
            $table->string('gps_coordinates');
            $table->unsignedInteger('max_people');
            $table->string('publication_state')->default('published');
            $table->timestamp('published_at')->nullable();
            $table->unsignedBigInteger('version')->default(1);
            $table->timestamps();
            $table->unique(['user_id', 'client_uuid']);
        });

        Schema::create('crafts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('client_uuid');
            $table->string('photo_path')->nullable();
            $table->string('name');
            $table->string('raw_material');
            $table->unsignedInteger('quantity');
            $table->decimal('price', 10, 2);
            $table->string('publication_state')->default('published');
            $table->timestamp('published_at')->nullable();
            $table->unsignedBigInteger('version')->default(1);
            $table->timestamps();
            $table->unique(['user_id', 'client_uuid']);
        });

        Schema::create('meals', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('client_uuid');
            $table->string('meal_type');
            $table->string('dish_name');
            $table->string('time_window');
            $table->unsignedInteger('max_portions');
            $table->unsignedInteger('reserved_portions')->default(0);
            $table->decimal('price', 10, 2);
            $table->string('publication_state')->default('published');
            $table->timestamp('published_at')->nullable();
            $table->unsignedBigInteger('version')->default(1);
            $table->timestamps();
            $table->unique(['user_id', 'client_uuid']);
        });

        Schema::create('catalog_media', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('catalog_type');
            $table->uuid('catalog_client_uuid');
            $table->uuid('client_uuid');
            $table->string('disk');
            $table->string('path');
            $table->string('mime_type');
            $table->unsignedBigInteger('byte_size');
            $table->unsignedBigInteger('version')->default(1);
            $table->timestamps();
            $table->unique(['user_id', 'client_uuid']);
            $table->index(['user_id', 'catalog_type', 'catalog_client_uuid']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('catalog_media');
        Schema::dropIfExists('meals');
        Schema::dropIfExists('crafts');
        Schema::dropIfExists('trails');
        Schema::dropIfExists('boat_trips');
    }
};
