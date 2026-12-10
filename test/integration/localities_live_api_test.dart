import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:banzeiro_tour/core/services/api_service.dart';
import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/core/services/sync_coordinator.dart';
import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';

import '../support/offer_test_data.dart';

const _liveBase = String.fromEnvironment('LIVE_API_BASE_URL');
const _password = 'LocalReview-2026!';

void main() {
  test(
    'real API publishes four offline offers with covers, filters cached tourist data and revokes five sessions',
    () async {
      expect(Uri.parse(_liveBase).host, anyOf('127.0.0.1', 'localhost'));
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-live-localities-',
      );
      final client = _NetworkClient();
      final auth = ApiService(client: client, baseUrl: _liveBase);
      final run = createSyncId('review');
      final publicIds = <String>{};
      Future<(AuthenticatedProfile, String)> account(
        UserProfileType role,
      ) async {
        final email = 'review.${role.apiValue}@banzeiro.test';
        final login = await auth.login(email, _password);
        if (login is LoginAuthenticated) {
          return (AuthenticatedProfile.fromMap(login.user), login.token);
        }
        final result = await auth.register(
          RegistrationRequest(
            name: 'Revisão ${role.label}',
            email: email,
            password: _password,
            profileType: role,
            travelPreferences: role == UserProfileType.tourist
                ? {
                    'interests': ['natureza'],
                  }
                : null,
            phone: role.isProvider ? '+5592999990000' : null,
            serviceDescription: role.isProvider
                ? 'Ensaio em banco isolado de revisão.'
                : null,
            professionalMetadata: role.isProvider ? {'review': true} : null,
          ),
        );
        expect(result, isA<RegistrationAuthenticated>());
        final registered = result as RegistrationAuthenticated;
        return (
          AuthenticatedProfile(
            id: registered.user.id.toString(),
            name: registered.user.name,
            email: email,
            profileType: role.apiValue,
            verified: registered.user.verified ?? false,
          ),
          registered.token,
        );
      }

      SyncCoordinator coordinator(
        LocalDatabase database,
        OfflineSyncRepositories repositories,
        RemoteCatalogApi remote,
        AuthSession session,
      ) => SyncCoordinator(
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
      );
      try {
        final roles = [
          UserProfileType.boatman,
          UserProfileType.guide,
          UserProfileType.artisan,
          UserProfileType.cook,
        ];
        for (var i = 0; i < roles.length; i++) {
          final (profile, token) = await account(roles[i]);
          final session = AuthSession(storage: _Storage());
          await session.saveToken(token);
          final remote = RemoteCatalogApi(
            session: session,
            client: client,
            baseUrl: _liveBase,
          );
          final path = '${directory.path}/${roles[i].apiValue}';
          var database = await LocalDatabase.initialize(storagePath: path);
          var repositories = OfflineSyncRepositories.fromDatabase(
            database,
            loadLocalityAsset: () =>
                File('assets/data/tourist_localities.v1.json').readAsString(),
          );
          await repositories.localities!.initialize();
          await repositories.profiles.save(profile);
          final type = CatalogResourceType.values[i];
          final id = createSyncId('offer');
          final locality = i < 2
              ? 'am-iranduba-tumbira'
              : 'am-iranduba-sahu-ape';
          final data = {
            ...offerData(type, id),
            'public_title': 'Ensaio $run ${type.name}',
            'community': repositories.localities!.find(locality)!.displayName,
            'locality_id': locality,
            'location_version': 1,
            if (type == CatalogResourceType.crafts)
              'raw_material': 'Sementes Naturais',
            if (type == CatalogResourceType.meals)
              'meal_type': 'Almoço da Floresta',
            if (type == CatalogResourceType.meals)
              'time_window': '11:30 - 13:30',
          };
          client.offline = true;
          await OfflineCatalogRepository(
            database,
            ownerUserId: profile.id,
          ).saveOffer(type, id, data, imageBytes: offerPng);
          expect(database.syncOutbox.length, 2);
          await database.close();
          database = await LocalDatabase.initialize(storagePath: path);
          repositories = OfflineSyncRepositories.fromDatabase(
            database,
            loadLocalityAsset: () =>
                File('assets/data/tourist_localities.v1.json').readAsString(),
          );
          expect(database.syncOutbox.length, 2);
          expect(
            database.catalogBox(type.storageBox).values.single['locality_id'],
            locality,
          );
          client.offline = false;
          final sync = coordinator(database, repositories, remote, session);
          final result = await sync.synchronize();
          expect(result.error, isNull);
          expect(database.syncOutbox.values, isEmpty);
          final stored = database.catalogBox(type.storageBox).get(id) as Map;
          expect(stored['cover_url'], isNotNull);
          expect(stored['locality_id'], locality);
          publicIds.add(stored['public_id'] as String);
          await sync.puller.waitForPublicImages();
          sync.suspendSession();
          await sync.markLogoutStarted();
          await session.finishLogout();
          await sync.clearActiveSession();
          await remote.revokeToken(token);
          await expectLater(
            remote.profile(),
            throwsA(isA<RemoteUnauthorizedException>()),
          );
          expect(database.catalogBox(type.storageBox).values, isNotEmpty);
          await database.close();
        }
        final (profile, token) = await account(UserProfileType.tourist);
        final session = AuthSession(storage: _Storage());
        await session.saveToken(token);
        final remote = RemoteCatalogApi(
          session: session,
          client: client,
          baseUrl: _liveBase,
        );
        var database = await LocalDatabase.initialize(
          storagePath: '${directory.path}/tourist',
        );
        var repositories = OfflineSyncRepositories.fromDatabase(
          database,
          loadLocalityAsset: () =>
              File('assets/data/tourist_localities.v1.json').readAsString(),
        );
        await repositories.localities!.refresh(remote.localities);
        await repositories.profiles.save(profile);
        final sync = coordinator(database, repositories, remote, session);
        await sync.puller.pullPublicExperiences(
          profile.id,
          localityId: 'am-iranduba',
          query: run,
        );
        await sync.puller.waitForPublicImages();
        final items = (await repositories.publicExperiences.list())
            .where((item) => publicIds.contains(item.id))
            .toList();
        expect(items, hasLength(4));
        expect(
          items.where((item) => item.matchesLocality('am-iranduba-tumbira')),
          hasLength(2),
        );
        final communityPage = await remote.publicExperiences(
          localityId: 'am-iranduba-tumbira',
          query: run,
        );
        expect(communityPage.items, hasLength(2));
        final emptyPage = await remote.publicExperiences(
          localityId: 'am-tefe',
          query: run,
        );
        expect(emptyPage.items, isEmpty);
        await repositories.localities!.select(
          profile.id,
          'am-iranduba-tumbira',
        );
        await database.close();
        client.offline = true;
        database = await LocalDatabase.initialize(
          storagePath: '${directory.path}/tourist',
        );
        repositories = OfflineSyncRepositories.fromDatabase(
          database,
          loadLocalityAsset: () =>
              File('assets/data/tourist_localities.v1.json').readAsString(),
        );
        await repositories.localities!.initialize();
        final cached = (await repositories.publicExperiences.list())
            .where((item) => publicIds.contains(item.id))
            .toList();
        expect(cached, hasLength(4));
        expect(
          await repositories.localities!.selection(profile.id),
          'am-iranduba-tumbira',
        );
        for (final item in cached) {
          expect(item.imageRevision, isNotNull);
          expect(
            await repositories.publicImages!.read(item.id, item.imageRevision!),
            isNotNull,
          );
        }
        await session.finishLogout();
        await repositories.profiles.clearActive();
        expect(await repositories.profiles.readActive(), isNull);
        expect(await repositories.publicExperiences.list(), isNotEmpty);
        client.offline = false;
        await remote.revokeToken(token);
        final checkSession = AuthSession(storage: _Storage());
        await checkSession.saveToken(token);
        await expectLater(
          RemoteCatalogApi(
            session: checkSession,
            client: client,
            baseUrl: _liveBase,
          ).profile(),
          throwsA(isA<RemoteUnauthorizedException>()),
        );
        await database.close();
      } finally {
        client.close();
        await Hive.close();
        await directory.delete(recursive: true);
      }
    },
    skip: _liveBase.isEmpty,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

class _Storage implements KeyValueStorage {
  final values = <String, String>{};
  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}

class _NetworkClient extends http.BaseClient {
  final _inner = http.Client();
  bool offline = false;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (offline) throw http.ClientException('Offline mode');
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
