<?php

namespace Tests\Feature;

use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class BackfillCatalogCoversTest extends TestCase
{
    use RefreshDatabase;

    public function test_managed_cover_is_migrated_once_and_cleanup_resumes_after_interruption(): void
    {
        Storage::fake('public');
        Storage::fake('local');
        $owner = User::factory()->create(['profile_type' => 'artesa']);
        $craft = Craft::factory()->for($owner)->create(['photo_path' => Storage::disk('public')->url('legacy/piece.jpg')]);
        $media = CatalogMedia::factory()->for($owner)->create([
            'catalog_type' => 'crafts', 'catalog_client_uuid' => $craft->client_uuid,
            'disk' => 'public', 'path' => 'legacy/piece.jpg',
        ]);
        Storage::disk('public')->put('legacy/piece.jpg', 'original image');

        $this->artisan('app:backfill-catalog-covers')->assertSuccessful();
        $this->artisan('app:backfill-catalog-covers')->assertSuccessful();

        Storage::disk('local')->assertExists('legacy/piece.jpg');
        Storage::disk('public')->assertMissing('legacy/piece.jpg');
        $this->assertSame('original image', Storage::disk('local')->get('legacy/piece.jpg'));
        $this->assertSame('local', $media->fresh()->disk);
        $this->assertSame($media->id, $craft->fresh()->cover_media_id);
        $this->assertSame(2, $craft->fresh()->version);
        Storage::disk('public')->put('legacy/piece.jpg', 'original image');
        $this->artisan('app:backfill-catalog-covers')->assertSuccessful();
        Storage::disk('public')->assertMissing('legacy/piece.jpg');
    }

    public function test_unresolved_or_missing_images_do_not_get_assigned_or_deleted(): void
    {
        Storage::fake('public');
        Storage::fake('local');
        $owner = User::factory()->create(['profile_type' => 'artesa']);
        $other = User::factory()->create(['profile_type' => 'artesa']);
        $craft = Craft::factory()->for($owner)->create(['photo_path' => 'https://example.test/external.jpg']);
        $media = CatalogMedia::factory()->for($owner)->create([
            'catalog_type' => 'crafts', 'catalog_client_uuid' => $craft->client_uuid,
            'disk' => 'public', 'path' => 'legacy/unresolved.jpg',
        ]);
        CatalogMedia::factory()->for($other)->create([
            'catalog_type' => 'crafts', 'catalog_client_uuid' => $craft->client_uuid,
            'disk' => 'public', 'path' => 'legacy/other.jpg',
        ]);
        Storage::disk('public')->put($media->path, 'unresolved image');

        $this->artisan('app:backfill-catalog-covers')->assertFailed();

        Storage::disk('public')->assertExists('legacy/unresolved.jpg');
        $this->assertSame('public', $media->fresh()->disk);
        $this->assertNull($craft->fresh()->cover_media_id);
        $this->assertCount(0, Storage::disk('local')->allFiles());
    }
}
