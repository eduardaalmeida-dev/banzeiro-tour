import 'dart:async';
import 'dart:convert';

import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'uses the existing session token for the cached profile request',
    () async {
      late http.Request captured;
      final api = RemoteCatalogApi(
        session: await _session(),
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'id': 7,
              'name': 'Ana',
              'email': 'ana@example.test',
              'profile_type': 'barqueiro',
              'verified': true,
            }),
            200,
          );
        }),
      );

      final profile = await api.profile();

      expect(profile.id, '7');
      expect(captured.headers['authorization'], 'Bearer session-token');
      expect(captured.headers['accept'], 'application/json');
      expect(captured.url, Uri.parse('${RemoteCatalogApi.defaultBaseUrl}/me'));
    },
  );

  test(
    'maps idempotent catalog responses and excludes local-only metadata',
    () async {
      late http.Request captured;
      final api = RemoteCatalogApi(
        session: await _session(),
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'data': {
                'id': 10,
                'client_uuid': 'trip-1',
                'type': 'boat-trips',
                'data': {'boat_name': 'Voadeira'},
                'version': 1,
              },
            }),
            201,
          );
        }),
      );

      final item = await api.upsertCatalog(
        CatalogResourceType.boatTrips,
        clientUuid: 'trip-1',
        version: 0,
        payload: {
          'id': 'trip-1',
          'boat_name': 'Voadeira',
          'owner_user_id': 'provider-1',
          'sync_status': 'pending',
          'version': 0,
        },
      );

      expect(item['version'], 1);
      expect(captured.method, 'POST');
      expect(
        captured.url,
        Uri.parse('${RemoteCatalogApi.defaultBaseUrl}/me/catalog/boat-trips'),
      );
      expect(jsonDecode(captured.body), {
        'boat_name': 'Voadeira',
        'client_uuid': 'trip-1',
      });
    },
  );

  test(
    'reads the owner catalog with an authorized pagination cursor',
    () async {
      late http.Request captured;
      final api = RemoteCatalogApi(
        session: await _session(),
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 1,
                  'client_uuid': 'trip-1',
                  'data': {'boat_name': 'Voadeira'},
                },
              ],
              'next_cursor': '20',
            }),
            200,
          );
        }),
      );

      final page = await api.ownCatalog(
        CatalogResourceType.boatTrips,
        cursor: '0',
      );

      expect(page.items.single['client_uuid'], 'trip-1');
      expect(page.nextCursor, '20');
      expect(captured.url.queryParameters['cursor'], '0');
      expect(captured.headers['authorization'], 'Bearer session-token');
    },
  );

  test('maps conflict, public page, and network timeout failures', () async {
    final conflictApi = RemoteCatalogApi(
      session: await _session(),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'current': {'client_uuid': 'trip-1', 'version': 2},
          }),
          409,
        ),
      ),
    );
    await expectLater(
      conflictApi.upsertCatalog(
        CatalogResourceType.boatTrips,
        clientUuid: 'trip-1',
        version: 1,
        payload: const {'boat_name': 'Voadeira'},
      ),
      throwsA(
        isA<RemoteConflictException>().having(
          (error) => error.current['version'],
          'canonical version',
          2,
        ),
      ),
    );

    final pageApi = RemoteCatalogApi(
      session: await _session(),
      client: MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'data': [
                {
                  'id': 'boats:trip-1',
                  'category': 'boats',
                  'title': 'Manaus → Tumbira',
                  'provider_name': 'Ana',
                  'price': 90,
                },
              ],
              'next_cursor': '20',
            }),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    final page = await pageApi.publicExperiences(
      category: 'boats',
      cursor: '0',
    );
    expect(page.items.single.providerName, 'Ana');
    expect(page.nextCursor, '20');

    final timeoutApi = RemoteCatalogApi(
      session: await _session(),
      requestTimeout: Duration.zero,
      client: MockClient((_) => Completer<http.Response>().future),
    );
    await expectLater(
      timeoutApi.profile(),
      throwsA(isA<RemoteNetworkException>()),
    );
  });
}

Future<AuthSession> _session() async {
  final storage = _MemoryStorage();
  final session = AuthSession(storage: storage);
  await session.saveToken('session-token');
  return session;
}

class _MemoryStorage implements KeyValueStorage {
  final Map<String, String> _values = {};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }
}
