import 'dart:convert';
import 'dart:typed_data';

import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';

Uint8List get offerPng => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGPQmOgKAAHjAP/Giw6fAAAAAElFTkSuQmCC',
);

Map<String, dynamic> offerData(CatalogResourceType type, String id) => {
  'id': id,
  'public_title': 'Oferta $id',
  'offer_description': 'Descrição própria de $id',
  'community': 'Tumbira',
  'presentation_version': 1,
  ...switch (type) {
    CatalogResourceType.boatTrips => {
      'boat_name': 'Voadeira',
      'origin': 'Manaus',
      'destination': 'Tumbira',
      'departure_time': '08:30',
      'max_capacity': 8,
      'current_booked': 2,
      'price_per_seat': 90,
      'price_unit': 'seat',
    },
    CatalogResourceType.trails => {
      'name': 'Samaúma',
      'duration': '2h',
      'level': 'Moderada',
      'max_people': 8,
      'gps_coordinates': 'COORDENADA PRIVADA',
      'price': 85,
      'price_unit': 'person',
    },
    CatalogResourceType.crafts => {
      'name': 'Colar',
      'raw_material': 'Sementes',
      'quantity': 3,
      'photo_path': 'placeholder://craft',
      'price': 45,
      'price_unit': 'piece',
    },
    CatalogResourceType.meals => {
      'dish_name': 'Peixe',
      'meal_type': 'Almoço',
      'time_window': '12h–14h',
      'max_portions': 10,
      'reserved_portions': 2,
      'price': 35,
      'price_unit': 'portion',
    },
  },
};
