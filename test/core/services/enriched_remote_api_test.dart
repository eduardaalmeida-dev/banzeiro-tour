import 'dart:async';
import 'dart:convert';

import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/offer_test_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<RemoteCatalogApi> api(http.Client client, {Duration? timeout}) async {
    final session = AuthSession(storage: _Storage());
    await session.saveToken('private-token');
    return RemoteCatalogApi(
      session: session,
      client: client,
      baseUrl: 'https://api.example/api',
      requestTimeout: timeout ?? const Duration(seconds: 5),
    );
  }

  test('reads the actual flat canonical response and never sends local image paths', () async {
    final remote = await api(
      MockClient((request) async {
        expect(jsonDecode(request.body), {
          'public_title': 'Oferta real',
          'offer_description': 'Texto próprio',
          'community': 'Tumbira',
          'price': 85,
          'presentation_version': 1,
          'price_unit': 'person',
          'client_uuid': 'item',
        });
        return http.Response(
          jsonEncode({
            'id': 1,
            'client_uuid': 'item',
            'public_id': 'trails:public',
            'version': 1,
            'data': {'public_title': 'Oferta real'},
          }),
          201,
        );
      }),
    );
    final item = await remote.upsertCatalog(
      CatalogResourceType.trails,
      clientUuid: 'item',
      version: 0,
      payload: {
        'public_title': 'Oferta real',
        'offer_description': 'Texto próprio',
        'community': 'Tumbira',
        'price': 85,
        'presentation_version': 1,
        'price_unit': 'person',
        'local_cover_path': 'hive://private',
        'cover_url': 'private-url',
        'cover_media_uuid': 'private-media',
        'photo_path': 'private-path',
        'public_id': 'forged',
        'local_revision': 9,
        'sync_conflict_local': {},
      },
    );
    expect(item['public_id'], 'trails:public');
    expect(item['data']['public_title'], 'Oferta real');
  });
  test(
    'multipart sends PNG bytes with its true extension and canonical version',
    () async {
      final remote = await api(
        MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer private-token');
          expect(
            request.headers['content-type'],
            startsWith('multipart/form-data;'),
          );
          final body = latin1.decode(request.bodyBytes);
          expect(body, contains('filename="cover-id.png"'));
          expect(body, contains('content-type: image/png'));
          expect(body, contains('name="role"\r\n\r\ncover'));
          expect(body, contains('name="item_version"\r\n\r\n3'));
          return http.Response('{"id":7,"item":{"version":4}}', 201);
        }),
      );
      expect(
        (await remote.uploadMedia(
          PendingMedia(
            id: 'cover-id',
            ownerUserId: 'owner',
            resourceType: CatalogResourceType.trails,
            resourceId: 'item',
            bytes: offerPng,
            createdAt: DateTime.utc(2026),
            itemVersion: 3,
          ),
        ))['item']['version'],
        4,
      );
    },
  );
  for (final status in [401, 409, 422]) {
    test('upload maps HTTP $status without accepting a false ACK', () async {
      final remote = await api(
        MockClient(
          (_) async => http.Response(
            '{"current":{"version":4},"errors":{"file":["inválido"]}}',
            status,
          ),
        ),
      );
      await expectLater(
        remote.uploadMedia(
          PendingMedia(
            id: 'cover',
            ownerUserId: 'owner',
            resourceType: CatalogResourceType.trails,
            resourceId: 'item',
            bytes: offerPng,
            createdAt: DateTime.utc(2026),
            itemVersion: 3,
          ),
        ),
        throwsA(switch (status) {
          401 => isA<RemoteUnauthorizedException>(),
          409 => isA<RemoteConflictException>(),
          _ => isA<RemoteApiException>(),
        }),
      );
    });
  }
  test(
    'public downloads use the API origin and never attach the private token',
    () async {
      var requests = 0;
      final remote = await api(
        MockClient((request) async {
          requests++;
          expect(request.headers.containsKey('authorization'), isFalse);
          expect(request.followRedirects, isFalse);
          return http.Response.bytes(offerPng, 200);
        }),
      );
      expect(
        await remote.downloadPublicCover('/api/experiences/public/cover/image'),
        offerPng,
      );
      for (final url in [
        'https://other.example/image',
        'https://user@api.example/image',
        'file:///private',
      ]) {
        await expectLater(
          remote.downloadPublicCover(url),
          throwsA(isA<RemoteApiException>()),
        );
      }
      expect(requests, 1);
    },
  );
  for (final entry in <String, http.Response>{
    'redirect': http.Response(
      '',
      302,
      headers: {'location': 'https://other.example'},
    ),
    'invalid format': http.Response('<svg/>', 200),
    'oversized': http.Response.bytes(List.filled(5 * 1024 * 1024 + 1, 0), 200),
  }.entries) {
    test('public download rejects ${entry.key}', () async {
      final remote = await api(MockClient((_) async => entry.value));
      await expectLater(
        remote.downloadPublicCover('/cover'),
        throwsA(isA<RemoteApiException>()),
      );
    });
  }
  test('upload timeout leaves the caller able to retry', () async {
    final remote = await api(
      MockClient((_) => Completer<http.Response>().future),
      timeout: Duration.zero,
    );
    await expectLater(
      remote.uploadMedia(
        PendingMedia(
          id: 'cover',
          ownerUserId: 'owner',
          resourceType: CatalogResourceType.trails,
          resourceId: 'item',
          bytes: offerPng,
          createdAt: DateTime.utc(2026),
          itemVersion: 1,
        ),
      ),
      throwsA(isA<TimeoutException>()),
    );
  });
}

class _Storage implements KeyValueStorage {
  final _values = <String, String>{};
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
