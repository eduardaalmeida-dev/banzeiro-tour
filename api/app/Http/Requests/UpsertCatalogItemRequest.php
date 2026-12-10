<?php

namespace App\Http\Requests;

use Illuminate\Contracts\Validation\ValidationRule;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpsertCatalogItemRequest extends FormRequest
{
    protected function prepareForValidation(): void
    {
        $values = [];
        foreach (['price', 'price_per_seat'] as $field) {
            if (is_string($this->input($field))) {
                $values[$field] = str_replace(',', '.', trim($this->input($field)));
            }
        }
        $this->merge($values);
    }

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
        $enriched = $this->has('presentation_version');
        $located = $this->exists('location_version') || $this->exists('locality_id');
        $textPresence = $enriched ? 'required' : 'sometimes';
        $unit = match ($this->route('type')) {
            'boat-trips' => 'seat',
            'trails' => 'person',
            'crafts' => 'piece',
            'meals' => 'portion',
            default => abort(404),
        };
        $priceRules = $enriched
            ? ['required', 'numeric', 'gt:0', 'max:99999999.99', 'decimal:0,2']
            : ['required', 'numeric', 'gt:0'];
        $base = [
            'client_uuid' => ['required', 'uuid'],
            'publication_state' => ['sometimes', Rule::in(['published'])],
            'presentation_version' => ['sometimes', 'required', 'integer', Rule::in([1])],
            'public_title' => [$textPresence, 'required', 'string', 'max:255'],
            'offer_description' => [$textPresence, 'required', 'string', 'max:10000'],
            'community' => $located ? ['exclude'] : [$textPresence, 'required', 'string', 'max:255'],
            'location_version' => $located ? ['required', 'integer', Rule::in([1])] : ['sometimes'],
            'locality_id' => $located ? ['required', 'string', 'max:120', Rule::exists('localities', 'id')->where('active', true)] : ['sometimes'],
            'price_unit' => [$textPresence, 'required', Rule::in([$unit])],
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
                'price_per_seat' => $priceRules,
            ],
            'trails' => [...$base,
                'name' => ['required', 'string', 'max:255'],
                'level' => ['required', Rule::in(['Leve', 'Moderada', 'Selva Densa'])],
                'duration' => ['required', 'string', 'max:255'],
                'gps_coordinates' => ['required', 'string', 'max:255'],
                'max_people' => ['required', 'integer', 'between:1,30'],
                'price' => [$enriched ? 'required' : 'sometimes', 'numeric', 'gt:0', 'max:99999999.99', 'decimal:0,2'],
            ],
            'crafts' => [...$base,
                'name' => ['required', 'string', 'max:255'],
                'raw_material' => ['required', Rule::in(['Sementes Naturais', 'Madeira Caída', 'Fibra de Arumã'])],
                'quantity' => ['required', 'integer', 'between:0,99'],
                'price' => $priceRules,
            ],
            'meals' => [...$base,
                'meal_type' => ['required', Rule::in(['Café Regional', 'Almoço da Floresta', 'Merenda'])],
                'dish_name' => ['required', 'string', 'max:255'],
                'time_window' => ['required', 'string', 'max:255'],
                'max_portions' => ['required', 'integer', 'between:1,100'],
                'reserved_portions' => ['sometimes', 'integer', 'min:0', 'lte:max_portions'],
                'price' => $priceRules,
            ],
            default => abort(404),
        };
    }
}
