import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/catalog_image_repositories.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/catalog_remote_client.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/offer_test_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late LocalDatabase database;
  late OfflineSyncRepositories repositories;
  late OfflineCatalogRepository catalog;
  late _Remote remote;
  late DateTime now;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('enriched-offers-');
    database = await LocalDatabase.initialize(storagePath: directory.path);
    repositories = OfflineSyncRepositories.fromDatabase(database);
    catalog = OfflineCatalogRepository(database, ownerUserId: 'provider');
    remote = _Remote();
    now = DateTime.utc(2030);
  });
  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });

  Future<SyncDispatchResult> dispatch({bool Function()? session}) {
    now = now.add(const Duration(seconds: 2));
    return SyncDispatcher(
      database: database,
      outbox: repositories.outbox,
      pendingMedia: repositories.pendingMedia,
      remote: remote,
      clock: () => now,
    ).dispatch('provider', isCurrentSession: session);
  }

  test('four categories survive restart, upload and separate offline tourist storage', () async {
    for (final type in CatalogResourceType.values) {
      await catalog.saveOffer(
        type,
        type.name,
        offerData(type, type.name),
        imageBytes: offerPng,
      );
    }
    await OfflineCatalogRepository(database, ownerUserId: 'another').saveOffer(
      CatalogResourceType.trails,
      'private-draft',
      offerData(CatalogResourceType.trails, 'private-draft'),
      imageBytes: offerPng,
    );
    await database.close();
    database = await LocalDatabase.initialize(storagePath: directory.path);
    repositories = OfflineSyncRepositories.fromDatabase(database);
    final result = await dispatch();
    expect(result.synchronized, 8);
    expect(remote.mediaVersions, everyElement(1));
    expect(database.syncOutbox.length, 2);
    final privateQueue = database.syncOutbox.toMap();
    for (final type in CatalogResourceType.values) {
      final stored = database.catalogBox(type.storageBox).get(type.name) as Map;
      expect(stored['version'], 2);
      expect(stored['sync_status'], 'synced');
      expect(
        await CatalogImageRepository(
          database,
          ownerUserId: 'provider',
        ).read(stored['local_cover_path'] as String),
        offerPng,
      );
    }
    await database.close();
    final touristDirectory = await Directory.systemTemp.createTemp(
      'enriched-tourist-',
    );
    try {
      database = await LocalDatabase.initialize(
        storagePath: touristDirectory.path,
      );
      repositories = OfflineSyncRepositories.fromDatabase(database);
      final puller = SyncPuller(
        database: database,
        repositories: repositories,
        remote: remote,
      );
      await puller.pullPublicExperiences('tourist');
      await puller.waitForPublicImages();
      await database.close();
      database = await LocalDatabase.initialize(
        storagePath: touristDirectory.path,
      );
      repositories = OfflineSyncRepositories.fromDatabase(database);
      final items = await repositories.publicExperiences.list();
      expect(items, hasLength(4));
      expect(items.map((item) => item.id).toSet(), hasLength(4));
      expect(
        database.boatTrips.isEmpty &&
            database.trails.isEmpty &&
            database.crafts.isEmpty &&
            database.meals.isEmpty,
        isTrue,
      );
      expect(database.syncOutbox.isEmpty, isTrue);
      for (final item in items) {
        expect(
          await repositories.publicExperiences.findById(item.id),
          isNotNull,
        );
        expect(item.description, startsWith('Descrição própria'));
        expect(item.community, 'Tumbira');
        expect(item.providerName, 'Ana real');
        expect(item.toMap().toString(), isNot(contains('COORDENADA PRIVADA')));
        expect(
          await repositories.publicImages!.read(item.id, item.imageRevision),
          offerPng,
        );
      }
      await database.close();
    } finally {
      await touristDirectory.delete(recursive: true);
      database = await LocalDatabase.initialize(storagePath: directory.path);
    }
    expect(database.syncOutbox.toMap(), privateQueue);
  });

  for (final failure in [
    const RemoteNetworkException(),
    const RemoteConflictException(current: {'version': 4}),
    const RemoteApiException(422),
    const RemoteUnauthorizedException(),
  ]) {
    test('creation $failure prevents upload and retains owner data', () async {
      await catalog.saveOffer(
        CatalogResourceType.trails,
        'item',
        offerData(CatalogResourceType.trails, 'item'),
        imageBytes: offerPng,
      );
      remote.failure = failure;
      await dispatch();
      expect(remote.mediaVersions, isEmpty);
      expect(database.pendingMedia.length, 1);
      expect(database.trails.length, 1);
      if (failure is RemoteApiException && failure.statusCode == 422) {
        expect(
          (database.trails.get('item') as Map)['sync_error'],
          contains('Corrija o cadastro'),
        );
        await catalog.saveOffer(
          CatalogResourceType.trails,
          'item',
          offerData(CatalogResourceType.trails, 'corrigido')..['id'] = 'item',
        );
        remote.failure = null;
        expect((await dispatch()).synchronized, 1);
        expect((await dispatch()).synchronized, 1);
      }
    });
  }

  test(
    'late upsert ACK preserves the newer text, image and successor version',
    () async {
      final type = CatalogResourceType.trails;
      await catalog.saveOffer(
        type,
        'item',
        offerData(type, 'item'),
        imageBytes: offerPng,
      );
      remote.beforeUpsert = () async {
        remote.beforeUpsert = null;
        await catalog.saveOffer(type, 'item', {
          ...offerData(type, 'item'),
          'public_title': 'Edição nova',
        }, imageBytes: offerPng);
      };
      await dispatch();
      expect(
        (database.trails.get('item') as Map)['public_title'],
        'Edição nova',
      );
      expect(remote.mediaVersions, isEmpty);
      expect((await dispatch()).synchronized, 2);
      expect(remote.versions, [0, 1]);
      expect(
        remote.records.values.single['data']['public_title'],
        'Edição nova',
      );
      expect(database.syncOutbox.isEmpty, isTrue);
    },
  );

  test('lost POST ACK followed by an edit reconciles through PATCH', () async {
    final type = CatalogResourceType.trails;
    await catalog.saveOffer(type, 'item', offerData(type, 'item'));
    remote.loseUpsertResponse = true;
    expect((await dispatch()).failed, 1);
    await catalog.saveOffer(type, 'item', {
      ...offerData(type, 'item'),
      'public_title': 'Título corrigido',
    });
    await dispatch();
    expect(
      (database.trails.get('item') as Map)['public_title'],
      'Título corrigido',
    );
    expect(database.syncOutbox.length, 1);
    await dispatch();
    expect(remote.versions, [0, 0, 1]);
    expect(
      remote.records.values.single['data']['public_title'],
      'Título corrigido',
    );
    expect(database.syncOutbox.isEmpty, isTrue);
  });

  test(
    'late media ACK preserves a replacement image and rebases its successor',
    () async {
      final type = CatalogResourceType.trails;
      await catalog.saveOffer(
        type,
        'item',
        offerData(type, 'item'),
        imageBytes: offerPng,
      );
      String? replacementPath;
      remote.beforeUpload = () async {
        remote.beforeUpload = null;
        final current = Map<String, dynamic>.from(
          database.trails.get('item') as Map,
        );
        final saved = await catalog.saveOffer(type, 'item', {
          ...current,
          'public_title': 'Capa e texto novos',
        }, imageBytes: offerPng);
        replacementPath = saved['local_cover_path'] as String;
      };
      await dispatch();
      final stored = database.trails.get('item') as Map;
      expect(stored['public_title'], 'Capa e texto novos');
      expect(stored['local_cover_path'], replacementPath);
      expect(database.syncOutbox.length, 2);
      await dispatch();
      expect(remote.versions, [0, 2]);
      expect(remote.records.values.single['version'], 4);
      expect(
        (database.trails.get('item') as Map)['local_cover_path'],
        replacementPath,
      );
      expect(database.syncOutbox.isEmpty, isTrue);
    },
  );

  test('own catalog response from an expired session is not applied', () async {
    final page = Completer<RemoteOwnCatalogPageData>();
    var current = true;
    remote.ownPage = page.future;
    final puller = SyncPuller(
      database: database,
      repositories: repositories,
      remote: remote,
    );
    final pending = puller.pullOwnCatalog(
      'provider',
      resourceTypes: [CatalogResourceType.trails],
      isCurrentSession: () => current,
    );
    current = false;
    page.complete(
      const RemoteOwnCatalogPageData(
        items: [
          {
            'client_uuid': 'remote',
            'data': {'name': 'Do not apply'},
          },
        ],
      ),
    );
    expect((await pending).catalogUpdated, 0);
    expect(database.trails.isEmpty, isTrue);
  });

  test('failed image retries and refreshed fields replace the saved public revision', () async {
    final type = CatalogResourceType.trails;
    await catalog.saveOffer(
      type,
      'item',
      offerData(type, 'item'),
      imageBytes: offerPng,
    );
    await dispatch();
    remote.download = () async => throw const RemoteNetworkException();
    final puller = SyncPuller(
      database: database,
      repositories: repositories,
      remote: remote,
    );
    await puller.pullPublicExperiences('tourist');
    await puller.waitForPublicImages();
    var item = (await repositories.publicExperiences.list()).single;
    expect(
      await repositories.publicImages!.read(item.id, item.imageRevision),
      isNull,
    );
    final canonical = remote.records.values.single;
    canonical['data'] = {
      ...canonical['data'] as Map,
      'public_title': 'Atualizada',
      'offer_description': 'Descrição atualizada',
      'price': 100,
      'cover_media_uuid': 'revision-new',
    };
    remote.download = null;
    await puller.pullPublicExperiences('tourist');
    await puller.waitForPublicImages();
    item = (await repositories.publicExperiences.list()).single;
    expect(item.title, 'Atualizada');
    expect(item.description, 'Descrição atualizada');
    expect(item.price, 100);
    expect(item.imageRevision, 'revision-new');
    expect(
      await repositories.publicImages!.read(item.id, 'revision-new'),
      offerPng,
    );
  });

  test('lost upload response retries the same UUID without another file or version', () async {
    await catalog.saveOffer(
      CatalogResourceType.crafts,
      'item',
      offerData(CatalogResourceType.crafts, 'item'),
      imageBytes: offerPng,
    );
    remote.loseUploadResponse = true;
    expect((await dispatch()).failed, 1);
    final queued = database.pendingMedia.keys.single;
    expect((await dispatch()).synchronized, 1);
    expect(remote.mediaIds, {queued});
    expect(remote.records.values.single['version'], 2);
    expect((database.crafts.get('item') as Map)['cover_media_uuid'], queued);
  });

  test(
    'account change while a response is in flight leaves its operation pending',
    () async {
      await catalog.saveOffer(
        CatalogResourceType.trails,
        'item',
        offerData(CatalogResourceType.trails, 'item'),
        imageBytes: offerPng,
      );
      var current = true;
      remote.beforeUpsert = () async {
        current = false;
      };
      expect((await dispatch(session: () => current)).synchronized, 0);
      expect((database.trails.get('item') as Map)['version'] ?? 0, 0);
      expect(
        database.syncOutbox.values.whereType<Map>().every(
          (raw) =>
              raw['owner_user_id'] == 'provider' && raw['status'] == 'pending',
        ),
        isTrue,
      );
      expect(remote.mediaIds, isEmpty);
    },
  );

  test('public refresh starts at page one and slow images never block durable text', () async {
    await catalog.saveOffer(
      CatalogResourceType.trails,
      'item',
      offerData(CatalogResourceType.trails, 'item'),
      imageBytes: offerPng,
    );
    await dispatch();
    final gate = Completer<Uint8List>();
    remote.download = () => gate.future;
    final puller = SyncPuller(
      database: database,
      repositories: repositories,
      remote: remote,
    );
    await puller.pullPublicExperiences('tourist');
    expect(await repositories.publicExperiences.list(), hasLength(1));
    await puller.pullPublicExperiences('tourist', loadMore: true);
    await puller.pullPublicExperiences('tourist');
    expect(remote.cursors, [null, 'next', null]);
    gate.complete(offerPng);
    await puller.waitForPublicImages();
    final item = (await repositories.publicExperiences.list()).single;
    expect(
      await repositories.publicImages!.read(item.id, item.imageRevision),
      offerPng,
    );
  });

  test('public image budget and revision cleanup leave pending private bytes intact', () async {
    await catalog.saveOffer(
      CatalogResourceType.trails,
      'item',
      offerData(CatalogResourceType.trails, 'item'),
      imageBytes: offerPng,
    );
    final privateBytes = database.catalogImages.toMap();
    final images = PublicExperienceImageRepository(database, byteBudget: 4);
    expect(await images.save('public', 'old', Uint8List(4)), isTrue);
    expect(await images.save('other', 'new', Uint8List(1)), isFalse);
    await database.publicExperiences.put('public', {'image_revision': 'new'});
    expect(await images.save('public', 'new', Uint8List(3)), isTrue);
    expect(await images.read('public', 'old'), isNull);
    expect(await images.save('other', 'new', Uint8List(1)), isTrue);
    expect(database.catalogImages.toMap(), privateBytes);
    expect(database.pendingMedia.length, 1);
  });
}

class _Remote implements CatalogRemoteClient, PublicCoverRemoteClient {
  final records = <String, Map<String, dynamic>>{};
  final mediaIds = <String>{};
  final mediaVersions = <int?>[];
  final versions = <int>[];
  final cursors = <String?>[];
  Object? failure;
  bool loseUploadResponse = false;
  bool loseUpsertResponse = false;
  Future<void> Function()? beforeUpsert;
  Future<void> Function()? beforeUpload;
  Future<Uint8List> Function()? download;
  Future<RemoteOwnCatalogPageData>? ownPage;

  @override
  Future<Map<String, dynamic>> upsertCatalog(
    CatalogResourceType resourceType, {
    required String clientUuid,
    required Map<String, dynamic> payload,
    required int version,
  }) async {
    versions.add(version);
    await beforeUpsert?.call();
    if (failure != null) throw failure!;
    final key = '${resourceType.name}:$clientUuid';
    if (version == 0 && records.containsKey(key)) return records[key]!;
    records[key] = {
      'id': records.length + 1,
      'public_id': '${resourceType.apiPath}:public-$clientUuid',
      'client_uuid': clientUuid,
      'type': resourceType.apiPath,
      'version': version + 1,
      'publication_state': 'published',
      'data': Map<String, dynamic>.from(payload),
    };
    if (loseUpsertResponse) {
      loseUpsertResponse = false;
      throw const RemoteNetworkException();
    }
    return records[key]!;
  }

  @override
  Future<Map<String, dynamic>> uploadMedia(PendingMedia media) async {
    mediaVersions.add(media.itemVersion);
    await beforeUpload?.call();
    final item = records['${media.resourceType.name}:${media.resourceId}']!;
    if (mediaIds.add(media.id)) {
      item['version'] = (item['version'] as int) + 1;
      item['data'] = {
        ...item['data'] as Map,
        'cover_media_uuid': media.id,
        'cover_url': 'https://api.example/cover/${media.id}',
      };
    }
    if (loseUploadResponse) {
      loseUploadResponse = false;
      throw const RemoteNetworkException();
    }
    return {'item': item, 'url': item['data']['cover_url']};
  }

  @override
  Future<RemoteCatalogPageData> publicExperiences({
    String? localityId,
    String? category,
    String? query,
    String? cursor,
  }) async {
    cursors.add(cursor);
    return RemoteCatalogPageData(
      nextCursor: 'next',
      items: records.values.map((item) {
        final data = item['data'] as Map;
        return PublicExperience(
          id: item['public_id'] as String,
          category: switch (item['type']) {
            'boat-trips' => 'boats',
            'meals' => 'food',
            final String type => type,
            _ => '',
          },
          title: data['public_title'] as String,
          providerName: 'Ana real',
          description: data['offer_description'] as String,
          community: data['community'] as String,
          price: (data['price'] ?? data['price_per_seat'] as num).toDouble(),
          priceUnit: data['price_unit'] as String,
          imageRevision: data['cover_media_uuid'] as String?,
          imageUrl: data['cover_url'] as String?,
        );
      }).toList(),
    );
  }

  @override
  Future<Uint8List> downloadPublicCover(String url) async =>
      download == null ? offerPng : download!();
  @override
  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  }) async =>
      ownPage == null ? const RemoteOwnCatalogPageData(items: []) : ownPage!;
  @override
  Future<AuthenticatedProfile> profile() => throw UnimplementedError();
}
