import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const presentation = OfferPresentation(
    title: 'Título da oferta',
    description: 'Descrição própria',
    community: 'Tumbira',
    priceUnit: 'person',
    version: 1,
    localCoverPath: 'hive://catalog-images/owner:trails:item:media',
    coverMediaUuid: 'media',
    coverUrl: 'https://api.example.test/cover',
  );

  test(
    'all categories keep presentation when copying operational and sync data',
    () {
      final base = {
        ...presentation.toMap(),
        'id': 'item',
        'price': 87.5,
        'max_people': 8,
        'max_capacity': 8,
        'max_portions': 4,
      };
      final metadata = CatalogSyncMetadata(ownerUserId: 'owner', version: 2);
      final maps = [
        BoatTrip.fromMap(base).copyWith(syncMetadata: metadata).toMap(),
        Trail.fromMap(base).copyWith(syncMetadata: metadata).toMap(),
        Craft.fromMap(base)
            .copyWith(quantity: 3, syncMetadata: metadata)
            .toMap(),
        Meal.fromMap(base)
            .copyWith(reservedPortions: 2, syncMetadata: metadata)
            .toMap(),
      ];
      for (final map in maps) {
        expect(map['public_title'], 'Título da oferta');
        expect(map['offer_description'], 'Descrição própria');
        expect(map['community'], 'Tumbira');
        expect(map['local_cover_path'], presentation.localCoverPath);
        expect(map['cover_url'], presentation.coverUrl);
        expect(map['version'], 2);
      }
      expect(Trail.fromMap(base).price, 87.5);
      expect(Trail.fromMap({'id': 'old'}).price, isNull);
      expect(
        Trail.fromMap({'id': 'old'})
            .toMap()
            .containsKey('presentation_version'),
        isFalse,
      );
    },
  );

  test(
    'public detail roundtrip keeps public identity and unknown legacy values',
    () {
      final item = PublicExperience.fromMap({
        'id': 'trails:public',
        'legacy_id': 'trails:private',
        'identity_version': 2,
        'projection_schema_version': 1,
        'category': 'trails',
        'title': 'Trilha',
        'provider_name': 'Guia',
        'provider_role': 'guia',
        'provider_verified': true,
        'community': 'Tumbira',
        'description': 'Oferta',
        'price': 87.5,
        'details': {'duration': '2h', 'level': 'Leve'},
        'image_revision': 'media',
      });
      final restored = PublicExperience.fromMap(item.toMap());
      expect(restored.id, 'trails:public');
      expect(restored.legacyId, 'trails:private');
      expect(restored.details['duration'], '2h');
      expect(restored.description, 'Oferta');
      expect(restored.providerVerified, isTrue);
      expect(
        PublicExperience.fromMap({
          'id': 'old',
          'description': 'Descrição geral antiga',
        }).description,
        isNull,
      );
    },
  );
}
