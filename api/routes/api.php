<?php

use App\Http\Controllers\Api\CatalogMediaController;
use App\Http\Controllers\Api\LocalityController;
use App\Http\Controllers\Api\LogoutController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ProviderCatalogController;
use App\Http\Controllers\Api\PublicExperienceController;
use App\Http\Controllers\Auth\RegisteredUserController;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Route;

Route::post('/login', function (Request $request) {
    $request->validate([
        'email' => 'required|email',
        'password' => 'required',
    ]);

    $user = User::where('email', $request->email)->first();

    if (! $user || ! Hash::check($request->password, $user->password)) {
        return response()->json([
            'message' => 'E-mail ou senha incorretos.',
        ], 401);
    }

    $token = $user->createToken('banzeiro-tour-token')->plainTextToken;

    return response()->json([
        'user' => $user,
        'token' => $token,
    ]);
});

Route::post('/register', [RegisteredUserController::class, 'store']);

Route::get('/experiences', PublicExperienceController::class);
Route::get('/localities', LocalityController::class);
Route::get('/experiences/{publicId}/cover/{mediaUuid}', [CatalogMediaController::class, 'show'])->name('experiences.cover');

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', LogoutController::class);
    Route::get('/me', ProfileController::class);
    Route::get('/me/catalog/{type}', [ProviderCatalogController::class, 'index']);
    Route::post('/me/catalog/{type}', [ProviderCatalogController::class, 'store']);
    Route::patch('/me/catalog/{type}/{clientUuid}', [ProviderCatalogController::class, 'update']);
    Route::post('/me/catalog/{type}/{clientUuid}/media', [CatalogMediaController::class, 'store']);
});
