import 'dart:convert';
import 'dart:math';

enum CatalogResourceType {
  boatTrips('boat-trips', 'boat_trips'),
  trails('trails', 'trails'),
  crafts('crafts', 'crafts'),
  meals('meals', 'meals');

  const CatalogResourceType(this.apiPath, this.storageBox);

  final String apiPath;
  final String storageBox;

  static CatalogResourceType? fromStorageBox(String value) {
    for (final type in values) {
      if (type.storageBox == value) {
        return type;
      }
    }
    return null;
  }
}

class AuthenticatedProfile {
  const AuthenticatedProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.profileType,
    this.serviceDescription,
    this.verified = false,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final String profileType;
  final String? serviceDescription;
  final bool verified;
  final DateTime? updatedAt;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'email': email,
    'profile_type': profileType,
    if (serviceDescription != null) 'service_description': serviceDescription,
    'verified': verified,
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
  };

  factory AuthenticatedProfile.fromMap(Map<dynamic, dynamic> map) =>
      AuthenticatedProfile(
        id: _string(map['id']),
        name: _string(map['name']),
        email: _string(map['email']),
        profileType: _string(map['profile_type']),
        serviceDescription: _optionalString(map['service_description']),
        verified: map['verified'] == true,
        updatedAt: _date(map['updated_at']),
      );
}

class PublicExperience {
  const PublicExperience({
    required this.id,
    required this.category,
    required this.title,
    required this.providerName,
    this.subtitle,
    this.description,
    this.imageUrl,
    this.price,
    this.priceUnit,
    this.availability,
    this.updatedAt,
    this.community,
    this.localityId,
    this.localityName,
    this.municipalityId,
    this.municipalityName,
    this.localityCatalogVersion,
    this.providerRole,
    this.providerVerified = false,
    this.details = const {},
    this.imageRevision,
    this.cachedAt,
    this.legacyId,
    this.identityVersion = 2,
    this.projectionSchemaVersion = 1,
  });

  final String id;
  final String category;
  final String title;
  final String providerName;
  final String? subtitle;
  final String? description;
  final String? imageUrl;
  final double? price;
  final String? priceUnit;
  final String? availability;
  final DateTime? updatedAt;
  final String? community;
  final String? localityId;
  final String? localityName;
  final String? municipalityId;
  final String? municipalityName;
  final int? localityCatalogVersion;

  bool matchesLocality(String? id) =>
      id == null || localityId == id || municipalityId == id;
  final String? providerRole;
  final bool providerVerified;
  final Map<String, dynamic> details;
  final String? imageRevision;
  final DateTime? cachedAt;
  final String? legacyId;
  final int identityVersion;
  final int projectionSchemaVersion;

  Map<String, dynamic> toMap() => {
    'id': id,
    'category': category,
    'title': title,
    'provider_name': providerName,
    'identity_version': identityVersion,
    'projection_schema_version': projectionSchemaVersion,
    if (community != null) 'community': community,
    if (localityId != null) 'locality_id': localityId,
    if (localityName != null) 'locality_name': localityName,
    if (municipalityId != null) 'municipality_id': municipalityId,
    if (municipalityName != null) 'municipality_name': municipalityName,
    if (localityCatalogVersion != null)
      'locality_catalog_version': localityCatalogVersion,
    if (providerRole != null) 'provider_role': providerRole,
    'provider_verified': providerVerified,
    'details': details,
    if (imageRevision != null) 'image_revision': imageRevision,
    if (legacyId != null) 'legacy_id': legacyId,
    if (cachedAt != null) 'cached_at': cachedAt!.toIso8601String(),
    if (subtitle != null) 'subtitle': subtitle,
    if (description != null) 'description': description,
    if (imageUrl != null) 'image_url': imageUrl,
    if (price != null) 'price': price,
    if (priceUnit != null) 'price_unit': priceUnit,
    if (availability != null) 'availability': availability,
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
  };

  factory PublicExperience.fromMap(Map<dynamic, dynamic> map) =>
      PublicExperience(
        id: _string(map['id']),
        category: _string(map['category']),
        title: _string(map['title']),
        providerName: _string(map['provider_name']),
        subtitle: _optionalString(map['subtitle']),
        description: _nonNegativeInt(map['projection_schema_version']) >= 1
            ? _optionalString(map['description'])
            : null,
        imageUrl: _optionalString(map['image_url']),
        price: _doubleOrNull(map['price']),
        priceUnit: _optionalString(map['price_unit']),
        availability: _optionalString(map['availability']),
        updatedAt: _date(map['updated_at']),
        community: _optionalString(map['community']),
        localityId: _optionalString(map['locality_id']),
        localityName: _optionalString(map['locality_name']),
        municipalityId: _optionalString(map['municipality_id']),
        municipalityName: _optionalString(map['municipality_name']),
        localityCatalogVersion: map['locality_catalog_version'] == null
            ? null
            : _nonNegativeInt(map['locality_catalog_version']),
        providerRole: _optionalString(map['provider_role']),
        providerVerified: map['provider_verified'] == true,
        details: Map.unmodifiable(_map(map['details'])),
        imageRevision: _optionalString(map['image_revision']),
        cachedAt: _date(map['cached_at']),
        legacyId: _optionalString(map['legacy_id']),
        identityVersion: _nonNegativeInt(map['identity_version']),
        projectionSchemaVersion: _nonNegativeInt(
          map['projection_schema_version'],
        ),
      );
}

enum SyncOperationKind { upsertCatalog, uploadMedia }

enum OutboxStatus { pending, syncing, synced, failed, conflict }

class SyncOperation {
  const SyncOperation({
    required this.id,
    required this.ownerUserId,
    required this.resourceType,
    required this.resourceId,
    required this.kind,
    required this.payload,
    required this.createdAt,
    this.status = OutboxStatus.pending,
    this.attemptCount = 0,
    this.nextAttemptAt,
    this.lastError,
  });

  final String id;
  final String ownerUserId;
  final CatalogResourceType resourceType;
  final String resourceId;
  final SyncOperationKind kind;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final OutboxStatus status;
  final int attemptCount;
  final DateTime? nextAttemptAt;
  final String? lastError;

  SyncOperation copyWith({
    OutboxStatus? status,
    int? attemptCount,
    DateTime? nextAttemptAt,
    String? lastError,
    Map<String, dynamic>? payload,
  }) => SyncOperation(
    id: id,
    ownerUserId: ownerUserId,
    resourceType: resourceType,
    resourceId: resourceId,
    kind: kind,
    payload: payload ?? this.payload,
    createdAt: createdAt,
    status: status ?? this.status,
    attemptCount: attemptCount ?? this.attemptCount,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    lastError: lastError ?? this.lastError,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'owner_user_id': ownerUserId,
    'resource_type': resourceType.storageBox,
    'resource_id': resourceId,
    'kind': kind.name,
    'payload': jsonDecode(jsonEncode(payload)),
    'created_at': createdAt.toIso8601String(),
    'status': status.name,
    'attempt_count': attemptCount,
    if (nextAttemptAt != null)
      'next_attempt_at': nextAttemptAt!.toIso8601String(),
    if (lastError != null) 'last_error': lastError,
  };

  factory SyncOperation.fromMap(Map<dynamic, dynamic> map) => SyncOperation(
    id: _string(map['id']),
    ownerUserId: _string(map['owner_user_id']),
    resourceType:
        CatalogResourceType.fromStorageBox(_string(map['resource_type'])) ??
        CatalogResourceType.boatTrips,
    resourceId: _string(map['resource_id']),
    kind: SyncOperationKind.values.firstWhere(
      (kind) => kind.name == map['kind'],
      orElse: () => SyncOperationKind.upsertCatalog,
    ),
    payload: _map(map['payload']),
    createdAt:
        _date(map['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    status: OutboxStatus.values.firstWhere(
      (status) => status.name == map['status'],
      orElse: () => OutboxStatus.pending,
    ),
    attemptCount: _nonNegativeInt(map['attempt_count']),
    nextAttemptAt: _date(map['next_attempt_at']),
    lastError: _optionalString(map['last_error']),
  );
}

class PendingMedia {
  const PendingMedia({
    required this.id,
    required this.ownerUserId,
    required this.resourceType,
    required this.resourceId,
    required this.bytes,
    required this.createdAt,
    this.mimeType = 'image/jpeg',
    this.uploaded = false,
    this.itemVersion,
  });

  final String id;
  final String ownerUserId;
  final CatalogResourceType resourceType;
  final String resourceId;
  final List<int> bytes;
  final DateTime createdAt;
  final String mimeType;
  final bool uploaded;
  final int? itemVersion;

  String get detectedMimeType {
    if (bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP') {
      return 'image/webp';
    }
    return mimeType;
  }

  String get fileExtension => switch (detectedMimeType) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    _ => 'jpg',
  };

  Map<String, dynamic> toMap() => {
    'id': id,
    'owner_user_id': ownerUserId,
    'resource_type': resourceType.storageBox,
    'resource_id': resourceId,
    'bytes': bytes,
    'created_at': createdAt.toIso8601String(),
    'mime_type': mimeType,
    'uploaded': uploaded,
    if (itemVersion != null) 'item_version': itemVersion,
  };

  factory PendingMedia.fromMap(Map<dynamic, dynamic> map) => PendingMedia(
    id: _string(map['id']),
    ownerUserId: _string(map['owner_user_id']),
    resourceType:
        CatalogResourceType.fromStorageBox(_string(map['resource_type'])) ??
        CatalogResourceType.crafts,
    resourceId: _string(map['resource_id']),
    bytes: _bytes(map['bytes']),
    createdAt:
        _date(map['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    mimeType: _string(map['mime_type'], fallback: 'image/jpeg'),
    uploaded: map['uploaded'] == true,
    itemVersion: map['item_version'] == null
        ? null
        : _nonNegativeInt(map['item_version']),
  );
}

String createSyncId(String prefix) {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String _string(Object? value, {String fallback = ''}) {
  final normalized = value?.toString().trim();
  return normalized == null || normalized.isEmpty ? fallback : normalized;
}

String? _optionalString(Object? value) {
  final normalized = value?.toString().trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

int _nonNegativeInt(Object? value) => switch (value) {
  int value => value < 0 ? 0 : value,
  num value => value < 0 ? 0 : value.toInt(),
  String value => int.tryParse(value) ?? 0,
  _ => 0,
};

double? _doubleOrNull(Object? value) => switch (value) {
  num value => value.toDouble(),
  String value => double.tryParse(value.replaceAll(',', '.')),
  _ => null,
};

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

List<int> _bytes(Object? value) => switch (value) {
  List<int> value => List<int>.unmodifiable(value),
  List value => List<int>.unmodifiable(
    value.whereType<num>().map((value) => value.toInt()),
  ),
  _ => const <int>[],
};
