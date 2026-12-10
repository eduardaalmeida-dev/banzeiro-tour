import 'dart:math';

class OfferPresentation {
  const OfferPresentation({
    this.title,
    this.description,
    this.community,
    this.localityId,
    this.locationVersion,
    this.priceUnit,
    this.version,
    this.localCoverPath,
    this.coverMediaUuid,
    this.coverUrl,
  });

  final String? title;
  final String? description;
  final String? community;
  final String? localityId;
  final int? locationVersion;
  final String? priceUnit;
  final int? version;
  final String? localCoverPath;
  final String? coverMediaUuid;
  final String? coverUrl;

  OfferPresentation copyWith({
    String? localCoverPath,
    String? coverMediaUuid,
    String? coverUrl,
  }) => OfferPresentation(
    title: title,
    description: description,
    community: community,
    localityId: localityId,
    locationVersion: locationVersion,
    priceUnit: priceUnit,
    version: version,
    localCoverPath: localCoverPath ?? this.localCoverPath,
    coverMediaUuid: coverMediaUuid ?? this.coverMediaUuid,
    coverUrl: coverUrl ?? this.coverUrl,
  );

  Map<String, dynamic> toMap() => {
    if (title != null) 'public_title': title,
    if (description != null) 'offer_description': description,
    if (community != null) 'community': community,
    if (localityId != null) 'locality_id': localityId,
    if (locationVersion != null) 'location_version': locationVersion,
    if (priceUnit != null) 'price_unit': priceUnit,
    if (version != null) 'presentation_version': version,
    if (localCoverPath != null) 'local_cover_path': localCoverPath,
    if (coverMediaUuid != null) 'cover_media_uuid': coverMediaUuid,
    if (coverUrl != null) 'cover_url': coverUrl,
  };

  factory OfferPresentation.fromMap(Map<dynamic, dynamic> map) =>
      OfferPresentation(
        title: _nullableString(map['public_title']),
        description: _nullableString(map['offer_description']),
        community: _nullableString(map['community']),
        localityId: _nullableString(map['locality_id']),
        locationVersion: map['location_version'] == null
            ? null
            : _nonNegativeInt(map['location_version']),
        priceUnit: _nullableString(map['price_unit']),
        version: map['presentation_version'] == null
            ? null
            : _nonNegativeInt(map['presentation_version']),
        localCoverPath: _nullableString(map['local_cover_path']),
        coverMediaUuid: _nullableString(map['cover_media_uuid']),
        coverUrl: _nullableString(map['cover_url']),
      );
}

enum CatalogSyncStatus {
  pending,
  syncing,
  synced,
  failed,
  conflict,
  draft,
  legacy,
}

class CatalogSyncMetadata {
  const CatalogSyncMetadata({
    this.ownerUserId,
    this.serverId,
    this.publicId,
    this.version = 0,
    this.publicationState = 'published',
    this.status = CatalogSyncStatus.pending,
    this.lastError,
    this.legacyUnowned = false,
    this.updatedAt,
  });

  final String? ownerUserId;
  final String? serverId;
  final String? publicId;
  final int version;
  final String publicationState;
  final CatalogSyncStatus status;
  final String? lastError;
  final bool legacyUnowned;
  final DateTime? updatedAt;

  CatalogSyncMetadata copyWith({
    String? ownerUserId,
    String? serverId,
    String? publicId,
    int? version,
    String? publicationState,
    CatalogSyncStatus? status,
    String? lastError,
    bool? legacyUnowned,
    DateTime? updatedAt,
  }) => CatalogSyncMetadata(
    ownerUserId: ownerUserId ?? this.ownerUserId,
    serverId: serverId ?? this.serverId,
    publicId: publicId ?? this.publicId,
    version: version ?? this.version,
    publicationState: publicationState ?? this.publicationState,
    status: status ?? this.status,
    lastError: lastError ?? this.lastError,
    legacyUnowned: legacyUnowned ?? this.legacyUnowned,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toMap() => {
    if (ownerUserId != null) 'owner_user_id': ownerUserId,
    if (serverId != null) 'server_id': serverId,
    if (publicId != null) 'public_id': publicId,
    'version': version,
    'publication_state': publicationState,
    'sync_status': status.name,
    if (lastError != null) 'sync_error': lastError,
    if (legacyUnowned) 'legacy_unowned': true,
    if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
  };

  factory CatalogSyncMetadata.fromMap(Map<dynamic, dynamic> map) {
    final statusValue = _string(map['sync_status']);
    return CatalogSyncMetadata(
      ownerUserId: _nullableString(map['owner_user_id']),
      serverId: _nullableString(map['server_id']),
      publicId: _nullableString(map['public_id']),
      version: _nonNegativeInt(map['version']),
      publicationState: _string(
        map['publication_state'],
        fallback: 'published',
      ),
      status: CatalogSyncStatus.values.firstWhere(
        (status) => status.name == statusValue,
        orElse: () => map['legacy_unowned'] == true
            ? CatalogSyncStatus.legacy
            : CatalogSyncStatus.pending,
      ),
      lastError: _nullableString(map['sync_error']),
      legacyUnowned: map['legacy_unowned'] == true,
      updatedAt: _dateTime(map['updated_at']),
    );
  }
}

enum TrailLevel {
  light('Leve'),
  moderate('Moderada'),
  denseForest('Selva Densa');

  const TrailLevel(this.label);

  final String label;

  static TrailLevel fromStorage(Object? value) => TrailLevel.values.firstWhere(
    (level) => level.label == value,
    orElse: () => TrailLevel.light,
  );
}

enum CraftMaterial {
  naturalSeeds('Sementes Naturais'),
  fallenWood('Madeira Caída'),
  arumaFiber('Fibra de Arumã');

  const CraftMaterial(this.label);

  final String label;

  static CraftMaterial fromStorage(Object? value) =>
      CraftMaterial.values.firstWhere(
        (material) => material.label == value,
        orElse: () => CraftMaterial.naturalSeeds,
      );
}

enum MealType {
  regionalBreakfast('Café Regional'),
  forestLunch('Almoço da Floresta'),
  snack('Merenda');

  const MealType(this.label);

  final String label;

  static MealType fromStorage(Object? value) => MealType.values.firstWhere(
    (type) => type.label == value,
    orElse: () => MealType.forestLunch,
  );
}

class BoatTrip {
  const BoatTrip({
    required this.id,
    required this.boatName,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.maxCapacity,
    required this.currentBooked,
    required this.pricePerSeat,
    this.presentation = const OfferPresentation(),
    this.syncMetadata = const CatalogSyncMetadata(),
  });

  final String id;
  final String boatName;
  final String origin;
  final String destination;
  final String departureTime;
  final int maxCapacity;
  final int currentBooked;
  final double pricePerSeat;
  final OfferPresentation presentation;
  final CatalogSyncMetadata syncMetadata;

  String get route => '$origin → $destination';
  double get amountToReceive => currentBooked * pricePerSeat;
  double get occupancy => maxCapacity == 0 ? 0 : currentBooked / maxCapacity;

  Map<String, dynamic> toMap() => {
    'id': id,
    'boat_name': boatName,
    'origin': origin,
    'destination': destination,
    'departure_time': departureTime,
    'max_capacity': maxCapacity,
    'current_booked': currentBooked,
    'price_per_seat': pricePerSeat,
    ...presentation.toMap(),
    ...syncMetadata.toMap(),
  };

  BoatTrip copyWith({
    CatalogSyncMetadata? syncMetadata,
    OfferPresentation? presentation,
  }) => BoatTrip(
    id: id,
    boatName: boatName,
    origin: origin,
    destination: destination,
    departureTime: departureTime,
    maxCapacity: maxCapacity,
    currentBooked: currentBooked,
    pricePerSeat: pricePerSeat,
    presentation: presentation ?? this.presentation,
    syncMetadata: syncMetadata ?? this.syncMetadata,
  );

  factory BoatTrip.fromMap(Map<dynamic, dynamic> map, {String? fallbackId}) =>
      BoatTrip(
        id: _string(map['id'], fallback: fallbackId),
        boatName: _string(map['boat_name']),
        origin: _string(map['origin']),
        destination: _string(map['destination']),
        departureTime: _string(map['departure_time']),
        maxCapacity: _positiveInt(map['max_capacity']),
        currentBooked: _clamp(
          _nonNegativeInt(map['current_booked']),
          0,
          _positiveInt(map['max_capacity']),
        ),
        pricePerSeat: _nonNegativeDouble(map['price_per_seat']),
        presentation: OfferPresentation.fromMap(map),
        syncMetadata: CatalogSyncMetadata.fromMap(map),
      );
}

class Trail {
  const Trail({
    required this.id,
    required this.name,
    required this.level,
    required this.duration,
    required this.gpsCoordinates,
    required this.maxPeople,
    this.price,
    this.presentation = const OfferPresentation(),
    this.syncMetadata = const CatalogSyncMetadata(),
  });

  final String id;
  final String name;
  final TrailLevel level;
  final String duration;
  final String gpsCoordinates;
  final int maxPeople;
  final double? price;
  final OfferPresentation presentation;
  final CatalogSyncMetadata syncMetadata;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'level': level.label,
    'duration': duration,
    'gps_coordinates': gpsCoordinates,
    'max_people': maxPeople,
    if (price != null) 'price': price,
    ...presentation.toMap(),
    ...syncMetadata.toMap(),
  };

  Trail copyWith({
    CatalogSyncMetadata? syncMetadata,
    OfferPresentation? presentation,
    double? price,
  }) => Trail(
    id: id,
    name: name,
    level: level,
    duration: duration,
    gpsCoordinates: gpsCoordinates,
    maxPeople: maxPeople,
    price: price ?? this.price,
    presentation: presentation ?? this.presentation,
    syncMetadata: syncMetadata ?? this.syncMetadata,
  );

  factory Trail.fromMap(Map<dynamic, dynamic> map, {String? fallbackId}) =>
      Trail(
        id: _string(map['id'], fallback: fallbackId),
        name: _string(map['name']),
        level: TrailLevel.fromStorage(map['level']),
        duration: _string(map['duration']),
        gpsCoordinates: _string(map['gps_coordinates']),
        maxPeople: _positiveInt(map['max_people']),
        price: map['price'] == null ? null : _nonNegativeDouble(map['price']),
        presentation: OfferPresentation.fromMap(map),
        syncMetadata: CatalogSyncMetadata.fromMap(map),
      );
}

class Craft {
  const Craft({
    required this.id,
    required this.photoPath,
    required this.name,
    required this.rawMaterial,
    required this.quantity,
    required this.price,
    this.presentation = const OfferPresentation(),
    this.syncMetadata = const CatalogSyncMetadata(),
  });

  final String id;
  final String photoPath;
  final String name;
  final CraftMaterial rawMaterial;
  final int quantity;
  final double price;
  final OfferPresentation presentation;
  final CatalogSyncMetadata syncMetadata;

  Craft copyWith({
    String? photoPath,
    int? quantity,
    CatalogSyncMetadata? syncMetadata,
    OfferPresentation? presentation,
  }) => Craft(
    id: id,
    photoPath: photoPath ?? this.photoPath,
    name: name,
    rawMaterial: rawMaterial,
    quantity: quantity ?? this.quantity,
    price: price,
    presentation: presentation ?? this.presentation,
    syncMetadata: syncMetadata ?? this.syncMetadata,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'photo_path': photoPath,
    'name': name,
    'raw_material': rawMaterial.label,
    'quantity': quantity,
    'price': price,
    ...presentation.toMap(),
    ...syncMetadata.toMap(),
  };

  factory Craft.fromMap(Map<dynamic, dynamic> map, {String? fallbackId}) =>
      Craft(
        id: _string(map['id'], fallback: fallbackId),
        photoPath: _string(
          map['photo_path'],
          fallback: CraftImagePath.placeholder,
        ),
        name: _string(map['name']),
        rawMaterial: CraftMaterial.fromStorage(map['raw_material']),
        quantity: _nonNegativeInt(map['quantity']),
        price: _nonNegativeDouble(map['price']),
        presentation: OfferPresentation.fromMap(map),
        syncMetadata: CatalogSyncMetadata.fromMap(map),
      );
}

class Meal {
  const Meal({
    required this.id,
    required this.mealType,
    required this.dishName,
    required this.timeWindow,
    required this.maxPortions,
    required this.reservedPortions,
    required this.price,
    this.presentation = const OfferPresentation(),
    this.syncMetadata = const CatalogSyncMetadata(),
  });

  final String id;
  final MealType mealType;
  final String dishName;
  final String timeWindow;
  final int maxPortions;
  final int reservedPortions;
  final double price;
  final OfferPresentation presentation;
  final CatalogSyncMetadata syncMetadata;

  double get reservationProgress =>
      maxPortions == 0 ? 0 : reservedPortions / maxPortions;

  Meal copyWith({
    int? reservedPortions,
    CatalogSyncMetadata? syncMetadata,
    OfferPresentation? presentation,
  }) => Meal(
    id: id,
    mealType: mealType,
    dishName: dishName,
    timeWindow: timeWindow,
    maxPortions: maxPortions,
    reservedPortions: reservedPortions ?? this.reservedPortions,
    price: price,
    presentation: presentation ?? this.presentation,
    syncMetadata: syncMetadata ?? this.syncMetadata,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'meal_type': mealType.label,
    'dish_name': dishName,
    'time_window': timeWindow,
    'max_portions': maxPortions,
    'reserved_portions': reservedPortions,
    'price': price,
    ...presentation.toMap(),
    ...syncMetadata.toMap(),
  };

  factory Meal.fromMap(Map<dynamic, dynamic> map, {String? fallbackId}) => Meal(
    id: _string(map['id'], fallback: fallbackId),
    mealType: MealType.fromStorage(map['meal_type']),
    dishName: _string(map['dish_name']),
    timeWindow: _string(map['time_window']),
    maxPortions: _positiveInt(map['max_portions']),
    reservedPortions: _clamp(
      _nonNegativeInt(map['reserved_portions']),
      0,
      _positiveInt(map['max_portions']),
    ),
    price: _nonNegativeDouble(map['price']),
    presentation: OfferPresentation.fromMap(map),
    syncMetadata: CatalogSyncMetadata.fromMap(map),
  );
}

abstract final class CraftImagePath {
  static const placeholder = 'asset://craft-placeholder';

  static String forCraft(String craftId) => 'hive://craft-images/$craftId';

  static bool isStoredImage(String value) =>
      value.startsWith('hive://craft-images/');
}

String createCatalogId(String prefix) {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String _string(Object? value, {String? fallback}) {
  final normalized = value?.toString().trim();
  return normalized == null || normalized.isEmpty
      ? (fallback ?? '')
      : normalized;
}

String? _nullableString(Object? value) {
  final normalized = value?.toString().trim();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

DateTime? _dateTime(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

int _positiveInt(Object? value) =>
    _nonNegativeInt(value).clamp(1, 1 << 31).toInt();

int _nonNegativeInt(Object? value) => switch (value) {
  int value => value < 0 ? 0 : value,
  num value => value < 0 ? 0 : value.toInt(),
  String value => int.tryParse(value) ?? 0,
  _ => 0,
};

double _nonNegativeDouble(Object? value) => switch (value) {
  num value => value < 0 ? 0 : value.toDouble(),
  String value =>
    (double.tryParse(value.replaceAll(',', '.')) ?? 0)
        .clamp(0, double.infinity)
        .toDouble(),
  _ => 0,
};

int _clamp(int value, int min, int max) => value.clamp(min, max).toInt();
