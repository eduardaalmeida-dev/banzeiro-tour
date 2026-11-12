<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\ProviderProfile;
use App\Models\Trail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PublicExperienceTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_feed_only_returns_published_items_from_verified_providers(): void
    {
        $boatman = $this->verifiedProvider('barqueiro', 'Raimundo Rio Negro');
        $guide = $this->verifiedProvider('guia', 'Marcos Apurinã');
        $pendingArtisan = $this->provider('artesa', false, 'Dona Pendente');
        $cook = $this->verifiedProvider('cozinheira', 'Dona Publicada');

        $boatTrip = BoatTrip::factory()->for($boatman)->create();
        $trail = Trail::factory()->for($guide)->create();
        Craft::factory()->for($pendingArtisan)->create();
        Meal::factory()->for($cook)->create(['publication_state' => 'draft']);

        $this->getJson('/api/experiences')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonFragment(['id' => "boat-trips:{$boatTrip->client_uuid}"])
            ->assertJsonFragment(['id' => "trails:{$trail->client_uuid}"])
            ->assertJsonMissingPath('data.0.email')
            ->assertJsonMissingPath('data.0.phone')
            ->assertJsonMissingPath('data.0.professional_metadata');
    }

    public function test_public_feed_returns_a_published_trail_from_an_automatically_verified_guide(): void
    {
        $registration = $this->postJson('/api/register', [
            'name' => 'Guia Homologado',
            'email' => 'guia-homologado@example.com',
            'password' => 'secret-pass',
            'profile_type' => 'guia',
            'phone' => '+5592999999999',
            'service_description' => 'Vivências guiadas na floresta.',
            'professional_metadata' => ['experience_years' => 5],
        ])
            ->assertCreated()
            ->assertJsonPath('user.verified', true);

        $guide = User::query()->findOrFail($registration->json('user.id'));
        $publishedTrail = Trail::factory()->for($guide)->create();
        $draftTrail = Trail::factory()->for($guide)->create([
            'publication_state' => 'draft',
            'published_at' => null,
        ]);

        $this->getJson('/api/experiences')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonFragment(['id' => "trails:{$publishedTrail->client_uuid}"])
            ->assertJsonMissing(['id' => "trails:{$draftTrail->client_uuid}"]);
    }

    public function test_public_feed_filters_searches_and_advances_cursor_without_duplicates(): void
    {
        $boatman = $this->verifiedProvider('barqueiro', 'Raimundo Rio Negro');
        $guide = $this->verifiedProvider('guia', 'Marcos Apurinã');
        $boatTrip = BoatTrip::factory()->for($boatman)->create();
        $trail = Trail::factory()->for($guide)->create();

        $this->getJson('/api/experiences?category=boats')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', "boat-trips:{$boatTrip->client_uuid}");

        $this->getJson('/api/experiences?query=raimundo')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.provider_name', 'Raimundo Rio Negro');

        $firstPage = $this->getJson('/api/experiences?per_page=1')->assertOk();
        $firstId = $firstPage->json('data.0.id');
        $nextCursor = $firstPage->json('next_cursor');

        $this->assertNotNull($nextCursor);

        $secondPage = $this->getJson("/api/experiences?per_page=1&cursor={$nextCursor}")
            ->assertOk()
            ->assertJsonCount(1, 'data');

        $this->assertNotSame($firstId, $secondPage->json('data.0.id'));
    }

    private function verifiedProvider(string $profileType, string $name): User
    {
        return $this->provider($profileType, true, $name);
    }

    private function provider(string $profileType, bool $verified, string $name): User
    {
        $user = User::factory()->create([
            'name' => $name,
            'profile_type' => $profileType,
        ]);
        ProviderProfile::factory()->for($user)->create(['verified' => $verified]);

        return $user;
    }
}
