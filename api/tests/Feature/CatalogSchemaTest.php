<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CatalogSchemaTest extends TestCase
{
    use RefreshDatabase;

    public function test_catalog_models_persist_operational_data_with_an_owner(): void
    {
        $owner = User::factory()->create(['profile_type' => 'artesa']);
        $boatTrip = BoatTrip::factory()->for($owner)->create();
        $trail = Trail::factory()->for($owner)->create();
        $craft = Craft::factory()->for($owner)->create();
        $meal = Meal::factory()->for($owner)->create();
        $media = CatalogMedia::factory()->for($owner)->create();

        $this->assertDatabaseHas('boat_trips', [
            'id' => $boatTrip->id,
            'user_id' => $owner->id,
            'client_uuid' => $boatTrip->client_uuid,
            'version' => 1,
        ]);
        $this->assertDatabaseHas('trails', [
            'id' => $trail->id,
            'user_id' => $owner->id,
            'client_uuid' => $trail->client_uuid,
            'version' => 1,
        ]);
        $this->assertDatabaseHas('crafts', [
            'id' => $craft->id,
            'user_id' => $owner->id,
            'client_uuid' => $craft->client_uuid,
            'version' => 1,
        ]);
        $this->assertDatabaseHas('meals', [
            'id' => $meal->id,
            'user_id' => $owner->id,
            'client_uuid' => $meal->client_uuid,
            'version' => 1,
        ]);
        $this->assertDatabaseHas('catalog_media', [
            'id' => $media->id,
            'user_id' => $owner->id,
            'client_uuid' => $media->client_uuid,
            'version' => 1,
        ]);

        $this->assertTrue($owner->boatTrips->contains($boatTrip));
        $this->assertTrue($owner->trails->contains($trail));
        $this->assertTrue($owner->crafts->contains($craft));
        $this->assertTrue($owner->meals->contains($meal));
        $this->assertTrue($owner->catalogMedia->contains($media));
    }
}
