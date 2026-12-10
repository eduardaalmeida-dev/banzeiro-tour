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
        Schema::create('localities', function (Blueprint $table) {
            $table->string('id', 120);
            $table->primary('id');
            $table->string('name');
            $table->string('kind', 20);
            $table->string('state', 2)->default('AM');
            $table->string('parent_id', 120)->nullable()->index();
            $table->foreign('parent_id')->references('id')->on('localities')->restrictOnDelete();
            $table->boolean('active')->default(true);
            $table->unsignedInteger('catalog_version');
            $table->date('researched_on');
            $table->json('sources');
            $table->string('territory')->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('localities');
    }
};
