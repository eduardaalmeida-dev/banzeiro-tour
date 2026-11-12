<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\UploadCatalogMediaRequest;
use App\Models\BoatTrip;
use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;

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

        $existing = CatalogMedia::query()
            ->where('user_id', $request->user()->id)
            ->where('client_uuid', $request->validated('client_uuid'))
            ->first();

        if ($existing !== null) {
            return response()->json($this->mediaData($existing));
        }

        $uploadedFile = $request->file('file');
        $path = $uploadedFile->store("catalog/{$type}/{$clientUuid}", 'public');
        $media = CatalogMedia::query()->create([
            'user_id' => $request->user()->id,
            'catalog_type' => $type,
            'catalog_client_uuid' => $clientUuid,
            'client_uuid' => $request->validated('client_uuid'),
            'disk' => 'public',
            'path' => $path,
            'mime_type' => $uploadedFile->getMimeType() ?? 'application/octet-stream',
            'byte_size' => $uploadedFile->getSize(),
            'version' => 1,
        ]);

        if ($item instanceof Craft) {
            $item->update(['photo_path' => Storage::disk('public')->url($path)]);
        }

        return response()->json($this->mediaData($media), 201);
    }

    /**
     * @return array<string, mixed>
     */
    private function mediaData(CatalogMedia $media): array
    {
        return [
            'id' => $media->id,
            'client_uuid' => $media->client_uuid,
            'url' => Storage::disk($media->disk)->url($media->path),
            'mime_type' => $media->mime_type,
            'byte_size' => $media->byte_size,
            'version' => $media->version,
        ];
    }
}
