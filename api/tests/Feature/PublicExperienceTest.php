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

    public function test_public_projection_uses_offer_data_and_category_details_without_private_profile_data(): void
    {
        $models = [BoatTrip::class => 'barqueiro', Trail::class => 'guia', Craft::class => 'artesa', Meal::class => 'cozinheira'];
        $items = [];
        foreach ($models as $model => $role) {
            $owner = $this->verifiedProvider($role, 'Prestador '.$role);
            $owner->providerProfile->update(['service_description' => 'Descrição geral privada de teste']);
            $items[] = $model::factory()->for($owner)->create([
                'public_title' => 'Título público '.$role,
                'offer_description' => 'Descrição exclusiva '.$role, 'community' => 'Tumbira',
                ...($model === Trail::class ? ['price' => 87.50, 'gps_coordinates' => 'coordenadas-privadas'] : []),
            ]);
        }

        $response = $this->getJson('/api/experiences')->assertOk()->assertJsonCount(4, 'data');

        $data = collect($response->json('data'))->keyBy('id');
        foreach ($items as $item) {
            $public = $data[$item->publicId()];
            $this->assertSame('Título público '.$item->user->profile_type, $public['title']);
            $this->assertSame($item->offer_description, $public['description']);
            $this->assertSame('Tumbira', $public['community']);
            $this->assertSame(2, $public['identity_version']);
            $this->assertTrue($public['provider_verified']);
        }
        $this->assertSame(87.5, $data[$items[1]->publicId()]['price']);
        $this->assertSame('por pessoa', $data[$items[1]->publicId()]['price_unit']);
        $this->assertSame($items[0]->departure_time, $data[$items[0]->publicId()]['details']['departure_time']);
        $this->assertSame($items[1]->duration, $data[$items[1]->publicId()]['details']['duration']);
        $this->assertSame($items[2]->raw_material, $data[$items[2]->publicId()]['details']['raw_material']);
        $this->assertSame($items[3]->time_window, $data[$items[3]->publicId()]['details']['time_window']);
        $encoded = json_encode($response->json(), JSON_UNESCAPED_UNICODE);
        foreach (['email', 'phone', 'owner_user_id', 'professional_metadata', 'gps_coordinates', 'coordenadas-privadas', 'Descrição geral privada de teste'] as $privateValue) {
            $this->assertStringNotContainsString($privateValue, $encoded);
        }
    }

    public function test_public_legacy_trail_keeps_unknown_offer_data_null_and_provider_changes_refresh_timestamp(): void
    {
        $this->travelTo(now()->setDate(2026, 12, 1)->startOfDay());
        $owner = $this->verifiedProvider('guia', 'Guia original');
        $trail = Trail::factory()->for($owner)->create(['updated_at' => '2026-12-01 00:00:00']);
        $owner->forceFill(['name' => 'Guia atualizado', 'updated_at' => '2026-12-10 00:00:00'])->save(['timestamps' => false]);

        $response = $this->getJson('/api/experiences')->assertOk();

        $response->assertJsonPath('data.0.title', $trail->name)->assertJsonPath('data.0.description', null)
            ->assertJsonPath('data.0.community', null)->assertJsonPath('data.0.price', null)
            ->assertJsonPath('data.0.provider_name', 'Guia atualizado')
            ->assertJsonPath('data.0.updated_at', '2026-12-10T00:00:00.000000Z');
    }

    public function test_public_identity_distinguishes_offers_with_the_same_client_uuid_from_different_owners(): void
    {
        $firstOwner = $this->verifiedProvider('guia', 'Primeiro guia');
        $secondOwner = $this->verifiedProvider('guia', 'Segundo guia');
        $sharedUuid = fake()->uuid();
        Trail::factory()->for($firstOwner)->create(['client_uuid' => $sharedUuid]);
        Trail::factory()->for($secondOwner)->create(['client_uuid' => $sharedUuid]);

        $response = $this->getJson('/api/experiences?category=trails')->assertOk()->assertJsonCount(2, 'data');

        $this->assertNotSame($response->json('data.0.id'), $response->json('data.1.id'));
    }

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
            ->assertJsonFragment(['id' => "boat-trips:{$boatTrip->public_uuid}"])
            ->assertJsonFragment(['id' => "trails:{$trail->public_uuid}"])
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
            ->assertJsonFragment(['id' => "trails:{$publishedTrail->public_uuid}"])
            ->assertJsonMissing(['id' => "trails:{$draftTrail->public_uuid}"]);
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
            ->assertJsonPath('data.0.id', "boat-trips:{$boatTrip->public_uuid}");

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
