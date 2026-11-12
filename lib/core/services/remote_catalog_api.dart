import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/offline_sync/catalog_remote_client.dart';
import '../../domain/offline_sync/offline_models.dart';
import 'auth_session.dart';

class RemoteApiException implements Exception {
  const RemoteApiException(this.statusCode, {this.payload});

  final int statusCode;
  final Map<String, dynamic>? payload;
}

class RemoteNetworkException implements Exception {
  const RemoteNetworkException();
}

class RemoteUnauthorizedException implements Exception {
  const RemoteUnauthorizedException();
}

class RemoteConflictException extends RemoteApiException {
  const RemoteConflictException({required this.current}) : super(409);

  final Map<String, dynamic> current;
}

class RemoteCatalogApi implements CatalogRemoteClient {
  RemoteCatalogApi({
    required this.session,
    http.Client? client,
    String? baseUrl,
    this.requestTimeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client(),
       _baseUrl = _normalizeBaseUrl(baseUrl ?? _environmentBaseUrl);

  static const String defaultBaseUrl = 'http://10.0.2.2:8000/api';
  static const String _environmentBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultBaseUrl,
  );

  final AuthSession session;
  final http.Client _client;
  final String _baseUrl;
  final Duration requestTimeout;

  @override
  Future<AuthenticatedProfile> profile() async {
    final response = await _authorizedGet('/me');
    return AuthenticatedProfile.fromMap(_jsonObject(response.body));
  }

  @override
  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  }) async {
    final response = await _authorizedGet(
      '/me/catalog/${resourceType.apiPath}',
      queryParameters: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final decoded = _jsonObject(response.body);
    final data = decoded['data'];
    if (data is! List) {
      throw const RemoteApiException(200);
    }
    return RemoteOwnCatalogPageData(
      items: data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false),
      nextCursor: decoded['next_cursor'] as String?,
    );
  }

  @override
  Future<Map<String, dynamic>> upsertCatalog(
    CatalogResourceType resourceType, {
    required String clientUuid,
    required Map<String, dynamic> payload,
    required int version,
  }) async {
    final requestPayload = {
      ..._serverPayload(payload),
      'client_uuid': clientUuid,
      if (version > 0) 'version': version,
    };
    final path = '/me/catalog/${resourceType.apiPath}';
    final response = version > 0
        ? await _authorizedJson('PATCH', '$path/$clientUuid', requestPayload)
        : await _authorizedJson('POST', path, requestPayload);

    if (response.statusCode == 409) {
      final current = _jsonObject(response.body)['current'];
      throw RemoteConflictException(
        current: current is Map ? Map<String, dynamic>.from(current) : const {},
      );
    }
    _ensureSuccess(response);
    final decoded = _jsonObject(response.body);
    final data = decoded['data'];
    if (data is! Map) {
      throw const RemoteApiException(200);
    }
    return Map<String, dynamic>.from(data);
  }

  @override
  Future<Map<String, dynamic>> uploadMedia(PendingMedia media) async {
    final token = await _token();
    final request =
        http.MultipartRequest(
            'POST',
            _uri(
              '/me/catalog/${media.resourceType.apiPath}/${media.resourceId}/media',
            ),
          )
          ..headers.addAll(_authorizedHeaders(token))
          ..fields['client_uuid'] = media.id
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              media.bytes,
              filename: '${media.id}.jpg',
            ),
          );
    final response = await _send(request);
    _ensureSuccess(response);
    return _jsonObject(response.body);
  }

  @override
  Future<RemoteCatalogPageData> publicExperiences({
    String? category,
    String? query,
    String? cursor,
  }) async {
    final parameters = <String, String>{
      if (category != null && category.isNotEmpty) 'category': category,
      if (query != null && query.isNotEmpty) 'query': query,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };
    final response = await _request(
      http.Request('GET', _uri('/experiences', parameters)),
    );
    _ensureSuccess(response);
    final decoded = _jsonObject(response.body);
    final data = decoded['data'];
    if (data is! List) {
      throw const RemoteApiException(200);
    }
    return RemoteCatalogPageData(
      items: data
          .whereType<Map>()
          .map(PublicExperience.fromMap)
          .toList(growable: false),
      nextCursor: decoded['next_cursor'] as String?,
    );
  }

  Future<http.Response> _authorizedGet(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final token = await _token();
    final response = await _request(
      http.Request('GET', _uri(path, queryParameters))
        ..headers.addAll(_authorizedHeaders(token)),
    );
    _ensureSuccess(response);
    return response;
  }

  Future<http.Response> _authorizedJson(
    String method,
    String path,
    Map<String, dynamic> payload,
  ) async {
    final token = await _token();
    final request = http.Request(method, _uri(path))
      ..headers.addAll({
        ..._authorizedHeaders(token),
        'Content-Type': 'application/json',
      })
      ..body = jsonEncode(payload);
    return _request(request);
  }

  Future<String> _token() async {
    final token = await session.readToken();
    if (token == null || token.trim().isEmpty) {
      throw const RemoteUnauthorizedException();
    }
    return token;
  }

  Future<http.Response> _request(http.BaseRequest request) async {
    try {
      return await _send(request);
    } on TimeoutException {
      throw const RemoteNetworkException();
    } on http.ClientException {
      throw const RemoteNetworkException();
    }
  }

  Future<http.Response> _send(http.BaseRequest request) async {
    final streamed = await _client.send(request).timeout(requestTimeout);
    return http.Response.fromStream(streamed).timeout(requestTimeout);
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    if (response.statusCode == 401) {
      throw const RemoteUnauthorizedException();
    }
    throw RemoteApiException(
      response.statusCode,
      payload: _tryJsonObject(response.body),
    );
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: queryParameters);

  Map<String, String> _authorizedHeaders(String token) => {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  static Map<String, dynamic> _serverPayload(Map<String, dynamic> payload) {
    const localKeys = {
      'id',
      'owner_user_id',
      'server_id',
      'version',
      'sync_status',
      'sync_error',
      'legacy_unowned',
    };
    return Map<String, dynamic>.fromEntries(
      payload.entries.where((entry) => !localKeys.contains(entry.key)),
    );
  }

  static Map<String, dynamic> _jsonObject(String body) {
    final decoded = _tryJsonObject(body);
    if (decoded == null) {
      throw const RemoteApiException(200);
    }
    return decoded;
  }

  static Map<String, dynamic>? _tryJsonObject(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    }
  }

  static String _normalizeBaseUrl(String value) {
    final normalized = value.trim().replaceFirst(RegExp(r'/+$'), '');
    return normalized.isEmpty ? defaultBaseUrl : normalized;
  }
}
