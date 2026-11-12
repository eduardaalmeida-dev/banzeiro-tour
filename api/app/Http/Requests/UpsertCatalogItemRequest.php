<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpsertCatalogItemRequest extends FormRequest
{
    /**
     * Determine if the user is authorized to make this request.
     */
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    /**
     * Get the validation rules that apply to the request.
     *
     * @return array<string, ValidationRule|array<mixed>|string>
     */
    public function rules(): array
    {
        $base = [
            'client_uuid' => ['required', 'uuid'],
            'publication_state' => ['sometimes', Rule::in(['published'])],
        ];

        if ($this->isMethod('patch')) {
            $base['version'] = ['required', 'integer', 'min:1'];
        }

        return match ($this->route('type')) {
            'boat-trips' => [...$base,
                'boat_name' => ['required', 'string', 'max:255'],
                'origin' => ['required', 'string', 'max:255'],
                'destination' => ['required', 'string', 'max:255'],
                'departure_time' => ['required', 'date_format:H:i'],
                'max_capacity' => ['required', 'integer', 'between:1,12'],
                'current_booked' => ['sometimes', 'integer', 'min:0', 'lte:max_capacity'],
                'price_per_seat' => ['required', 'numeric', 'gt:0'],
            ],
            'trails' => [...$base,
                'name' => ['required', 'string', 'max:255'],
                'level' => ['required', Rule::in(['Leve', 'Moderada', 'Selva Densa'])],
                'duration' => ['required', 'string', 'max:255'],
                'gps_coordinates' => ['required', 'string', 'max:255'],
                'max_people' => ['required', 'integer', 'between:1,30'],
            ],
            'crafts' => [...$base,
                'name' => ['required', 'string', 'max:255'],
                'raw_material' => ['required', Rule::in(['Sementes Naturais', 'Madeira Caída', 'Fibra de Arumã'])],
                'quantity' => ['required', 'integer', 'between:0,99'],
                'price' => ['required', 'numeric', 'gt:0'],
            ],
            'meals' => [...$base,
                'meal_type' => ['required', Rule::in(['Café Regional', 'Almoço da Floresta', 'Merenda'])],
                'dish_name' => ['required', 'string', 'max:255'],
                'time_window' => ['required', 'string', 'max:255'],
                'max_portions' => ['required', 'integer', 'between:1,100'],
                'reserved_portions' => ['sometimes', 'integer', 'min:0', 'lte:max_portions'],
                'price' => ['required', 'numeric', 'gt:0'],
            ],
            default => abort(404),
        };
    }
}
