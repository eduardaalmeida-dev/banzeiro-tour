import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/core/services/sync_coordinator.dart';
import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/data/repositories/provider_catalog_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:banzeiro_tour/presentation/provider/state/provider_catalog_controller.dart';

import '../../support/provider_catalog_fakes.dart';

void main() {
  test(
    'write started before logout cannot populate a new account controller',
    () async {
      final old = FakeProviderCatalogRepositories();
      final next = FakeProviderCatalogRepositories();
      final controller = ProviderCatalogController.withRepositories(
        old.value,
        profile: const AuthenticatedProfile(
          id: 'old',
          name: 'Old',
          email: 'old@test',
          profileType: 'barqueiro',
        ),
      );
      await controller.initialize();
      final pending = Completer<void>();
      old.boatTripRepository.pendingSave = pending;
      final write = controller.createBoatTrip(
        const BoatTrip(
          id: 'old-trip',
          boatName: 'Old boat',
          origin: 'A',
          destination: 'B',
          departureTime: '08:00',
          maxCapacity: 4,
          currentBooked: 0,
          pricePerSeat: 50,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      controller.deactivateProfile();
      await controller.activateProfile(
        const AuthenticatedProfile(
          id: 'next',
          name: 'Next',
          email: 'next@test',
          profileType: 'barqueiro',
        ),
        next.value,
      );
      pending.complete();
      await write;
      expect(controller.profile!.id, 'next');
      expect(controller.boatTrips.items, isEmpty);
      expect(old.boatTripRepository.saveCalls, 1);
      controller.dispose();
    },
  );
  test('late sync cannot restore logged-out account; pending work survives another account and restart', () async {
    final directory = await Directory.systemTemp.createTemp('banzeiro-logout-');
    final database = await LocalDatabase.initialize(
      storagePath: directory.path,
    );
    try {
      final storage = _Storage();
      final session = AuthSession(storage: storage);
      await session.saveToken('owner-token');
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      const owner = AuthenticatedProfile(
        id: 'owner',
        name: 'Dona',
        email: 'owner@test',
        profileType: 'barqueiro',
      );
      await repositories.profiles.save(owner);
      await OfflineCatalogRepository(
        database,
        ownerUserId: 'owner',
      ).saveBoatTrip(
        const BoatTrip(
          id: 'trip',
          boatName: 'Barco',
          origin: 'Manaus',
          destination: 'Tumbira',
          departureTime: '08:00',
          maxCapacity: 4,
          currentBooked: 0,
          pricePerSeat: 50,
        ),
      );
      await database.catalogImages.put('owner:photo', [1, 2, 3]);
      final started = Completer<void>();
      final response = Completer<http.Response>();
      final requests = <String>[];
      final remote = RemoteCatalogApi(
        session: session,
        client: MockClient((request) {
          requests.add(request.url.path);
          if (request.url.path.endsWith('/me')) {
            started.complete();
            return response.future;
          }
          return Future.value(
            http.Response(jsonEncode({'data': [], 'next_cursor': null}), 200),
          );
        }),
      );
      final controller = ProviderCatalogController.withRepositories(
        ProviderCatalogRepositories.fromDatabase(
          database,
          ownerUserId: 'owner',
        ),
        profile: owner,
      );
      await controller.initialize();
      final coordinator = SyncCoordinator(
        remote: remote,
        session: session,
        repositories: repositories,
        dispatcher: SyncDispatcher(
          database: database,
          outbox: repositories.outbox,
          pendingMedia: repositories.pendingMedia,
          remote: remote,
        ),
        puller: SyncPuller(
          database: database,
          repositories: repositories,
          remote: remote,
        ),
        onSignedOut: () async => controller.deactivateProfile(),
      );

      final flight = coordinator.synchronize();
      await started.future;
      coordinator.suspendSession();
      await coordinator.markLogoutStarted();
      await session.finishLogout();
      await coordinator.clearActiveSession();
      response.complete(http.Response(jsonEncode(owner.toMap()), 200));
      await flight;

      expect(await repositories.profiles.readActive(), isNull);
      expect(await session.readToken(), isNull);
      expect(controller.profile, isNull);
      expect(controller.boatTrips.items, isEmpty);
      expect(database.syncOutbox.length, 1);
      expect(database.catalogImages.get('owner:photo'), [1, 2, 3]);
      await coordinator.onConnectivityHint();
      expect(requests, hasLength(1));
      await coordinator.restoreCachedProfile();
      expect(coordinator.privateEnabled, isFalse);
      await session.saveToken('tourist-token');
      const tourist = AuthenticatedProfile(
        id: 'tourist',
        name: 'Visitante',
        email: 'tourist@test',
        profileType: 'turista',
      );
      await coordinator.activateAuthenticatedProfile(tourist);
      expect((await repositories.profiles.readActive())!.id, 'tourist');
      expect(database.syncOutbox.length, 1);
      expect(await session.readToken(), 'tourist-token');
      controller.dispose();
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });

  test('failed token deletion stays blocked across storage instances and can be retried', () async {
    final storage = _Storage();
    final session = AuthSession(storage: storage);
    await session.saveToken('token');
    storage.failDelete = true;
    await expectLater(session.finishLogout(), throwsStateError);
    expect(storage.values['banzeiro_auth_token'], 'token');
    expect(await session.readToken(), isNull);
    expect(await AuthSession(storage: storage).readToken(), isNull);
    storage.failDelete = false;
    await session.finishLogout();
    expect(storage.values.containsKey('banzeiro_auth_token'), isFalse);
    await session.saveToken('new-token');
    expect(await session.readToken(), 'new-token');
  });

  test('session transitions serialize and a failed transition does not block the next login', () async {
    final release = Completer<void>();
    final order = <int>[];
    final one = AuthSession.transition(() async {
      order.add(1);
      await release.future;
      order.add(2);
    });
    final two = AuthSession.transition(() async {
      order.add(3);
    });
    await Future<void>.delayed(Duration.zero);
    expect(order, [1]);
    release.complete();
    await Future.wait([one, two]);
    expect(order, [1, 2, 3]);
    await expectLater(
      AuthSession.transition(() async => throw StateError('failure')),
      throwsStateError,
    );
    expect(await AuthSession.transition(() async => 'next'), 'next');
  });
}

class _Storage implements KeyValueStorage {
  final values = <String, String>{};
  bool failDelete = false;
  @override
  Future<void> delete(String key) async {
    if (failDelete) throw StateError('storage failure');
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}
