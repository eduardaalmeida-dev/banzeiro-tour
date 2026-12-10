import 'dart:io';
import 'dart:typed_data';

import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/provider_catalog_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:banzeiro_tour/presentation/provider/state/provider_catalog_controller.dart';
import 'package:banzeiro_tour/presentation/provider/views/catalog_forms/boat_trip_form_page.dart';
import 'package:banzeiro_tour/presentation/provider/views/catalog_forms/trail_form_page.dart';
import 'package:banzeiro_tour/presentation/provider/views/catalog_forms/craft_form_page.dart';
import 'package:banzeiro_tour/presentation/provider/views/catalog_forms/meal_form_page.dart';
import 'package:banzeiro_tour/presentation/provider/views/catalog_forms/offer_presentation_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import '../../../support/offer_test_data.dart';
import '../../../support/locality_selection.dart';

void main() {
  late Directory directory;
  late LocalDatabase database;
  late ProviderCatalogController controller;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('offer-form-');
    database = await LocalDatabase.initialize(storagePath: directory.path);
    controller = ProviderCatalogController.withRepositories(
      ProviderCatalogRepositories.fromDatabase(database, ownerUserId: 'owner'),
      profile: const AuthenticatedProfile(
        id: 'owner',
        name: 'Ana',
        email: 'private@example.test',
        profileType: 'guia',
        verified: true,
      ),
    );
    await controller.initialize();
  });
  tearDown(() async {
    controller.dispose();
    await database.close();
    await directory.delete(recursive: true);
  });

  testWidgets(
    'camera, gallery, replacement, cancel and errors preserve the draft',
    (tester) async {
      final state = OfferFormState();
      addTearDown(state.dispose);
      final picker = _Picker();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OfferPresentationFields(
                state: state,
                unitLabel: 'por pessoa',
                type: CatalogResourceType.trails,
                controller: controller,
                photoPicker: picker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> pick(String key) async {
        final button = find.byKey(Key(key));
        await tester.ensureVisible(button);
        await _tapAndFinish(tester, button);
      }

      picker.result = offerPng;
      await pick('offer-camera');
      expect(picker.sources, [ImageSource.camera]);
      expect(state.imageBytes, offerPng);
      final previous = state.imageBytes;
      picker.result = null;
      await pick('offer-gallery');
      expect(identical(state.imageBytes, previous), isTrue);
      for (final error in [
        StateError('permission denied'),
        StateError('camera unavailable'),
      ]) {
        picker.error = error;
        await pick('offer-camera');
        expect(identical(state.imageBytes, previous), isTrue);
      }
      picker.error = null;
      for (final bytes in [
        Uint8List.fromList([1, 2]),
        Uint8List(5 * 1024 * 1024 + 1),
        offerPng.sublist(0, 8),
      ]) {
        picker.result = bytes;
        await pick('offer-gallery');
        expect(identical(state.imageBytes, previous), isTrue);
      }
      picker.result = Uint8List.fromList(offerPng);
      await pick('offer-gallery');
      expect(state.imageBytes, offerPng);
      expect(identical(state.imageBytes, previous), isFalse);
      expect(state.isPicking, isFalse);
      expect(database.syncOutbox.isEmpty, isTrue);
    },
  );

  testWidgets(
    'presentation requires independent bounded title, description and community',
    (tester) async {
      final state = OfferFormState();
      addTearDown(state.dispose);
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Form(
                key: form,
                child: OfferPresentationFields(
                  state: state,
                  unitLabel: 'por pessoa',
                  type: CatalogResourceType.trails,
                  controller: controller,
                  photoPicker: _Picker(),
                ),
              ),
            ),
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Informe o título público.'), findsOneWidget);
      expect(find.text('Informe a descrição da oferta.'), findsOneWidget);
      expect(find.text('Selecione uma comunidade/localidade ativa.'), findsOneWidget);
      state.title.text = 'a' * 256;
      state.description.text = 'd' * 10001;
      state.community.text = 'c' * 256;
      expect(form.currentState!.validate(), isFalse);
      state.title.text = 'Título real';
      state.description.text = 'Texto da oferta';
      state.community.text = 'Tumbira';
      await selectTumbira(tester);
      expect(form.currentState!.validate(), isTrue);
      await tester.runAsync(() async {
        await controller.createTrail(
          Trail.fromMap({
            ...offerData(CatalogResourceType.trails, 'first'),
            ...state.presentation('person').toMap(),
          }),
        );
        state.description.text = 'Outra descrição própria';
        await controller.createTrail(
          Trail.fromMap({
            ...offerData(CatalogResourceType.trails, 'second'),
            ...state.presentation('person').toMap(),
          }),
        );
      });
      expect(
        controller.trails.items.map((item) => item.presentation.description),
        ['Texto da oferta', 'Outra descrição própria'],
      );
    },
  );

  testWidgets(
    'Android recovery requires the same owner and category and original draft confirmation',
    (tester) async {
      await tester.runAsync(
        () => controller.rememberPhotoSelection(
          CatalogResourceType.trails,
          'original-draft',
        ),
      );
      final state = OfferFormState();
      addTearDown(state.dispose);
      final picker = _Picker()..lost = offerPng;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OfferPresentationFields(
                state: state,
                unitLabel: 'por pessoa',
                type: CatalogResourceType.trails,
                controller: controller,
                photoPicker: picker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fotografia recuperada'), findsOneWidget);
      expect(state.imageBytes, isNull);
      await _tapAndFinish(tester, find.text('Usar nesta oferta'));
      expect(state.id, 'original-draft');
      expect(state.imageBytes, offerPng);
      expect(database.syncOutbox.isEmpty, isTrue);
    },
  );

  for (final type in CatalogResourceType.values) {
    testWidgets(
      '$type edit enriches the same offer and preserves version, counters and cover',
      (tester) async {
        final data = {
          ...offerData(type, 'existing'),
          'owner_user_id': 'owner',
          'version': 7,
          'server_id': '5',
          'public_id': 'public:existing',
          'sync_status': 'synced',
          'cover_media_uuid': 'confirmed',
          'cover_url': 'https://api.example/cover',
        };
        await tester.runAsync(() async {
          await database.catalogBox(type.storageBox).put('existing', data);
          await controller.reload();
        });
        final form = switch (type) {
          CatalogResourceType.boatTrips => BoatTripFormPage(
            controller: controller,
            initial: BoatTrip.fromMap(data),
          ),
          CatalogResourceType.trails => TrailFormPage(
            controller: controller,
            initial: Trail.fromMap(data),
          ),
          CatalogResourceType.crafts => CraftFormPage(
            controller: controller,
            initial: Craft.fromMap(data),
          ),
          CatalogResourceType.meals => MealFormPage(
            controller: controller,
            initial: Meal.fromMap(data),
          ),
        };
        await tester.pumpWidget(MaterialApp(home: form));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('offer-description')),
          'Descrição própria editada',
        );
        await selectTumbira(tester);
        await _tapAndFinish(
          tester,
          find.byKey(const Key('catalog-form-submit')),
        );
        final box = database.catalogBox(type.storageBox);
        expect(box.length, 1);
        final stored = box.get('existing') as Map;
        expect(stored['offer_description'], 'Descrição própria editada');
        expect(stored['version'], 7);
        expect(stored['public_id'], 'public:existing');
        expect(stored['cover_media_uuid'], 'confirmed');
        expect(stored['cover_url'], 'https://api.example/cover');
        if (type == CatalogResourceType.boatTrips) {
          expect(stored['current_booked'], 2);
        }
        if (type == CatalogResourceType.meals) {
          expect(stored['reserved_portions'], 2);
        }
        expect(database.syncOutbox.length, 1);
        expect(database.pendingMedia.isEmpty, isTrue);
      },
    );
  }
  testWidgets('another account cannot open an offer edit', (tester) async {
    final data = {
      ...offerData(CatalogResourceType.trails, 'private'),
      'owner_user_id': 'another',
    };
    await tester.pumpWidget(
      MaterialApp(
        home: TrailFormPage(
          controller: controller,
          initial: Trail.fromMap(data),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Esta oferta não pode ser editada por esta conta.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('catalog-form-submit')), findsNothing);
    expect(find.text('COORDENADA PRIVADA'), findsNothing);
    expect(database.syncOutbox.isEmpty, isTrue);
  });
}

Future<void> _tapAndFinish(WidgetTester tester, Finder finder) async {
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pump(const Duration(milliseconds: 350));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

class _Picker implements OfferPhotoPicker {
  Uint8List? result;
  Uint8List? lost;
  Object? error;
  final sources = <ImageSource>[];
  @override
  Future<Uint8List?> pick(ImageSource source) async {
    sources.add(source);
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<Uint8List?> recoverLostImage() async => lost;
}
