<?php

namespace App\Policies;

use App\Models\CatalogMedia;
use App\Models\User;

class CatalogMediaPolicy
{
    /**
     * Determine whether the user can view any models.
     */
    public function viewAny(User $user): bool
    {
        return in_array($user->profile_type, ['barqueiro', 'guia', 'artesa', 'cozinheira'], true);
    }

    /**
     * Determine whether the user can view the model.
     */
    public function view(User $user, CatalogMedia $catalogMedia): bool
    {
        return $user->id === $catalogMedia->user_id;
    }

    /**
     * Determine whether the user can create models.
     */
    public function create(User $user): bool
    {
        return in_array($user->profile_type, ['barqueiro', 'guia', 'artesa', 'cozinheira'], true);
    }

    /**
     * Determine whether the user can update the model.
     */
    public function update(User $user, CatalogMedia $catalogMedia): bool
    {
        return $user->id === $catalogMedia->user_id;
    }

    /**
     * Determine whether the user can delete the model.
     */
    public function delete(User $user, CatalogMedia $catalogMedia): bool
    {
        return false;
    }

    /**
     * Determine whether the user can restore the model.
     */
    public function restore(User $user, CatalogMedia $catalogMedia): bool
    {
        return false;
    }

    /**
     * Determine whether the user can permanently delete the model.
     */
    public function forceDelete(User $user, CatalogMedia $catalogMedia): bool
    {
        return false;
    }
}
