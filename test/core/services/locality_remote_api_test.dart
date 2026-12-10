import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';

void main() {
  test('filtered pagination has independent cursors and reset starts at the first page', () async {
    final directory = await Directory.systemTemp.createTemp(
      'locality-cursors-',
    );
    final database = await LocalDatabase.initialize(
      storagePath: directory.path,
    );
    try {
      final requests = <http.Request>[];
      final api = RemoteCatalogApi(
        session: AuthSession(),
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({'data': [], 'next_cursor': 'next-${requests.length}'}),
            200,
          );
        }),
      );
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      final puller = SyncPuller(
        database: database,
        repositories: repositories,
        remote: api,
      );
      await puller.pullPublicExperiences(
        'public',
        localityId: 'am-iranduba',
        category: 'trails',
      );
      await puller.pullPublicExperiences(
        'public',
        localityId: 'am-manaus',
        category: 'trails',
      );
      await puller.pullPublicExperiences(
        'public',
        localityId: 'am-iranduba',
        category: 'trails',
        loadMore: true,
      );
      await puller.pullPublicExperiences(
        'public',
        localityId: 'am-iranduba',
        category: 'trails',
      );
      expect(requests[1].url.queryParameters.containsKey('cursor'), isFalse);
      expect(requests[2].url.queryParameters['cursor'], 'next-1');
      expect(requests[3].url.queryParameters.containsKey('cursor'), isFalse);
      expect(
        await repositories.metadata.cursor(
          'public',
          SyncPuller.publicScope(localityId: 'am-manaus', category: 'trails'),
        ),
        'next-2',
      );
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });

  test('older response cannot overwrite the newer cursor for the same geographic query', () async {
    final directory = await Directory.systemTemp.createTemp('locality-race-');
    final database = await LocalDatabase.initialize(
      storagePath: directory.path,
    );
    try {
      final responses = [
        Completer<http.Response>(),
        Completer<http.Response>(),
      ];
      final started = Completer<void>();
      var count = 0;
      final api = RemoteCatalogApi(
        session: AuthSession(),
        client: MockClient((request) {
          final index = count++;
          if (count == 2) started.complete();
          return responses[index].future;
        }),
      );
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      final puller = SyncPuller(
        database: database,
        repositories: repositories,
        remote: api,
      );
      final first = puller.pullPublicExperiences(
        'public',
        localityId: 'am-iranduba',
      );
      final second = puller.pullPublicExperiences(
        'public',
        localityId: 'am-iranduba',
      );
      await started.future;
      responses[1].complete(
        http.Response(jsonEncode({'data': [], 'next_cursor': 'new'}), 200),
      );
      await second;
      responses[0].complete(
        http.Response(jsonEncode({'data': [], 'next_cursor': 'old'}), 200),
      );
      await first;
      expect(
        await repositories.metadata.cursor(
          'public',
          SyncPuller.publicScope(localityId: 'am-iranduba'),
        ),
        'new',
      );
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });

  test('public reference and filter never send private token; revoke uses captured token only', () async {
    final requests = <http.Request>[];
    final api = RemoteCatalogApi(
      session: AuthSession(),
      baseUrl: 'http://example.test/api',
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/logout')) return http.Response('', 204);
        if (request.url.path.endsWith('/localities')) {
          return http.Response(jsonEncode({'version': 1, 'data': []}), 200);
        }
        return http.Response(
          jsonEncode({'data': [], 'next_cursor': null}),
          200,
        );
      }),
    );
    await api.localities();
    await api.publicExperiences(
      localityId: 'am-iranduba',
      category: 'trails',
      query: 'rio',
    );
    await api.revokeToken('captured-token');
    expect(requests[0].headers.containsKey('Authorization'), isFalse);
    expect(requests[1].url.queryParameters['locality_id'], 'am-iranduba');
    expect(requests[1].headers.containsKey('Authorization'), isFalse);
    expect(requests[2].headers['Authorization'], 'Bearer captured-token');
  });
}
