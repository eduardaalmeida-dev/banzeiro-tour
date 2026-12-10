import 'offline_models.dart';

import 'dart:typed_data';

abstract interface class PublicCoverRemoteClient {
  Future<Uint8List> downloadPublicCover(String url);
}

abstract interface class LocalityRemoteClient {
  Future<Map<String, dynamic>> localities();
}

abstract interface class SessionRemoteClient {
  Future<void> revokeToken(String token);
}

abstract interface class CatalogRemoteClient {
  Future<AuthenticatedProfile> profile();

  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  });

  Future<Map<String, dynamic>> upsertCatalog(
    CatalogResourceType resourceType, {
    required String clientUuid,
    required Map<String, dynamic> payload,
    required int version,
  });

  Future<Map<String, dynamic>> uploadMedia(PendingMedia media);

  Future<RemoteCatalogPageData> publicExperiences({
    String? localityId,
    String? category,
    String? query,
    String? cursor,
  });
}

class RemoteCatalogPageData {
  const RemoteCatalogPageData({required this.items, this.nextCursor});

  final List<PublicExperience> items;
  final String? nextCursor;
}

class RemoteOwnCatalogPageData {
  const RemoteOwnCatalogPageData({required this.items, this.nextCursor});

  final List<Map<String, dynamic>> items;
  final String? nextCursor;
}
