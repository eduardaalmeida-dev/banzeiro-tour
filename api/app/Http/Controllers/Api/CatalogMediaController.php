<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UploadCatalogMediaRequest;
use App\Http\Resources\CatalogItemResource;
use App\Models\BoatTrip;
use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;
use Throwable;

class CatalogMediaController extends Controller
{
    /**
     * @var array<string, class-string<Model>>
     */
    private const CATALOGS = [
        'boat-trips' => BoatTrip::class,
        'trails' => Trail::class,
        'crafts' => Craft::class,
        'meals' => Meal::class,
    ];

    public function store(
        UploadCatalogMediaRequest $request,
        string $type,
        string $clientUuid,
    ): JsonResponse {
        $model = self::CATALOGS[$type] ?? abort(404);
        $item = $model::query()
            ->where('user_id', $request->user()->id)
            ->where('client_uuid', $clientUuid)
            ->firstOrFail();
        Gate::forUser($request->user())->authorize('update', $item);
        Gate::forUser($request->user())->authorize('create', CatalogMedia::class);

        $newPath = null;
        try {
            return DB::transaction(function () use ($request, $model, $type, $clientUuid, &$newPath): JsonResponse {
                // Serialize UUID reuse across all catalog types for this owner.
                if (DB::connection()->getDriverName() === 'sqlite') {
                    // SQLite ignores FOR UPDATE: reserve the writer before any transactional read.
                    DB::table('users')->where('id', $request->user()->id)->update(['id' => $request->user()->id]);
                } else {
                    User::query()->whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
                }
                $item = $model::query()->where('user_id', $request->user()->id)
                    ->where('client_uuid', $clientUuid)->lockForUpdate()->firstOrFail();
                $existing = CatalogMedia::query()->where('user_id', $request->user()->id)
                    ->where('client_uuid', $request->validated('client_uuid'))->first();
                if ($existing !== null) {
                    if ($existing->catalog_type !== $type || $existing->catalog_client_uuid !== $clientUuid) {
                        return response()->json(['message' => 'Identificador de mídia já associado a outra oferta.'], 409);
                    }

                    return response()->json($this->mediaData($existing, $item, $request));
                }
                if ($request->has('item_version') && $item->version !== $request->integer('item_version')) {
                    return response()->json([
                        'message' => 'A oferta foi alterada em outro dispositivo.',
                        'current' => (new CatalogItemResource($item))->resolve($request),
                    ], 409);
                }
                $uploadedFile = $request->file('file');
                $newPath = $uploadedFile->storeAs(
                    "catalog/{$item->user_id}/{$type}/{$clientUuid}",
                    $request->validated('client_uuid').'.'.$uploadedFile->guessExtension(), 'local',
                );
                if ($newPath === false) {
                    throw new \RuntimeException('Não foi possível armazenar a imagem.');
                }
                $media = CatalogMedia::query()->create([
                    'user_id' => $item->user_id, 'catalog_type' => $type,
                    'catalog_client_uuid' => $clientUuid,
                    'client_uuid' => $request->validated('client_uuid'),
                    'disk' => 'local', 'path' => $newPath,
                    'mime_type' => $uploadedFile->getMimeType(), 'byte_size' => $uploadedFile->getSize(), 'version' => 1,
                ]);
                $modern = $request->input('role') === 'cover';
                if ($modern || $item->cover_media_id === null) {
                    $item->cover_media_id = $media->id;
                    $item->version++;
                    if ($item instanceof Craft) {
                        $item->photo_path = $media->coverUrl();
                    }
                    $item->save();
                }

                return response()->json($this->mediaData($media, $item->refresh(), $request), 201);
            }, 3);
        } catch (Throwable $error) {
            if (is_string($newPath) && ! CatalogMedia::query()->where('disk', 'local')->where('path', $newPath)->exists()) {
                Storage::disk('local')->delete($newPath);
            }
            throw $error;
        }
    }

    public function show(Request $request, string $publicId, string $mediaUuid): StreamedResponse
    {
        [$type, $publicUuid] = array_pad(explode(':', $publicId, 2), 2, null);
        $model = self::CATALOGS[$type] ?? abort(404);
        $item = $model::query()->with(['user.providerProfile', 'coverMedia'])
            ->where('public_uuid', $publicUuid)->firstOrFail();
        $media = $item->coverMedia;
        abort_unless($media !== null && $media->client_uuid === $mediaUuid && $media->matchesItem($item), 404);
        $public = $item->publication_state === 'published' && $item->user->providerProfile?->verified;
        $owner = $request->user('sanctum')?->id === $item->user_id;
        abort_unless($public || $owner, 404);
        abort_unless(Storage::disk($media->disk)->exists($media->path), 404);

        return Storage::disk($media->disk)->response($media->path, null, [
            'Content-Type' => $media->mime_type,
            'X-Content-Type-Options' => 'nosniff',
            'Cache-Control' => 'private, no-store',
        ]);
    }

    /**
     * @return array<string, mixed>
     */
    private function mediaData(CatalogMedia $media, Model $item, Request $request): array
    {
        return [
            'id' => $media->id,
            'client_uuid' => $media->client_uuid,
            'url' => $media->coverUrl($item),
            'mime_type' => $media->mime_type,
            'byte_size' => $media->byte_size,
            'version' => $media->version,
            'item' => (new CatalogItemResource($item))->resolve($request),
        ];
    }
}
