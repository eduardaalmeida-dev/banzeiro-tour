import 'package:flutter/foundation.dart';

import '../../../data/repositories/provider_catalog_repositories.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../../domain/provider_catalog/models.dart';

enum ProviderCatalogStatus { loading, ready, failure }

class ProviderCatalogState<T> {
  const ProviderCatalogState({
    required this.status,
    this.items = const [],
    this.error,
  });

  const ProviderCatalogState.loading()
    : this(status: ProviderCatalogStatus.loading);

  final ProviderCatalogStatus status;
  final List<T> items;
  final Object? error;

  bool get isEmpty => status == ProviderCatalogStatus.ready && items.isEmpty;

  ProviderCatalogState<T> ready(List<T> values) => ProviderCatalogState(
    status: ProviderCatalogStatus.ready,
    items: List.unmodifiable(values),
  );

  ProviderCatalogState<T> failure(Object value) => ProviderCatalogState(
    status: ProviderCatalogStatus.failure,
    items: items,
    error: value,
  );
}

typedef ProviderCatalogBootstrap =
    Future<ProviderCatalogRepositories> Function();

class ProviderCatalogController extends ChangeNotifier {
  factory ProviderCatalogController({
    required ProviderCatalogBootstrap bootstrap,
    AuthenticatedProfile? profile,
  }) => ProviderCatalogController._(bootstrap, profile: profile);

  ProviderCatalogController._(this._bootstrap, {this.profile});

  ProviderCatalogController.withRepositories(
    ProviderCatalogRepositories repositories, {
    this.profile,
  }) : _bootstrap = (() async => repositories),
       _repositories = repositories;

  final ProviderCatalogBootstrap _bootstrap;
  AuthenticatedProfile? profile;
  ProviderCatalogRepositories? _repositories;

  ProviderCatalogState<BoatTrip> _boatTrips =
      const ProviderCatalogState.loading();
  ProviderCatalogState<Trail> _trails = const ProviderCatalogState.loading();
  ProviderCatalogState<Craft> _crafts = const ProviderCatalogState.loading();
  ProviderCatalogState<Meal> _meals = const ProviderCatalogState.loading();
  bool _isWriting = false;
  Object? _operationError;
  int _generation = 0;
  bool _active = true;

  ProviderCatalogState<BoatTrip> get boatTrips => _boatTrips;
  ProviderCatalogState<Trail> get trails => _trails;
  ProviderCatalogState<Craft> get crafts => _crafts;
  ProviderCatalogState<Meal> get meals => _meals;
  bool get isWriting => _isWriting;
  Object? get operationError => _operationError;

  Future<void> initialize() => reload();

  Future<void> activateProfile(
    AuthenticatedProfile profile,
    ProviderCatalogRepositories repositories,
  ) async {
    this.profile = profile;
    _generation++;
    _active = true;
    _repositories = repositories;
    await reload();
  }

  Future<void> reload() async {
    if (!_active) return;
    final generation = _generation;
    _boatTrips = const ProviderCatalogState.loading();
    _trails = const ProviderCatalogState.loading();
    _crafts = const ProviderCatalogState.loading();
    _meals = const ProviderCatalogState.loading();
    _operationError = null;
    notifyListeners();

    try {
      final repositories = _repositories ?? await _bootstrap();
      if (generation != _generation) return;
      _repositories = repositories;
      final values = await Future.wait([
        repositories.boatTrips.list(),
        repositories.trails.list(),
        repositories.crafts.list(),
        repositories.meals.list(),
      ]);
      if (generation != _generation) return;
      _boatTrips = _boatTrips.ready(values[0] as List<BoatTrip>);
      _trails = _trails.ready(values[1] as List<Trail>);
      _crafts = _crafts.ready(values[2] as List<Craft>);
      _meals = _meals.ready(values[3] as List<Meal>);
    } catch (error) {
      if (generation != _generation) return;
      _boatTrips = _boatTrips.failure(error);
      _trails = _trails.failure(error);
      _crafts = _crafts.failure(error);
      _meals = _meals.failure(error);
    }
    notifyListeners();
  }

  void deactivateProfile() {
    _generation++;
    _active = false;
    profile = null;
    _repositories = null;
    _clearPrivateState();
    notifyListeners();
  }

  void _clearPrivateState() {
    _boatTrips = const ProviderCatalogState(
      status: ProviderCatalogStatus.ready,
    );
    _trails = const ProviderCatalogState(status: ProviderCatalogStatus.ready);
    _crafts = const ProviderCatalogState(status: ProviderCatalogStatus.ready);
    _meals = const ProviderCatalogState(status: ProviderCatalogStatus.ready);
    _operationError = null;
  }

  Future<void> createBoatTrip(BoatTrip trip, {Uint8List? imageBytes}) =>
      _write(() async {
        final generation = _generation;
        final repositories = await _requireRepositories();
        var pending = trip.copyWith(
          syncMetadata: _pendingMetadata(trip.syncMetadata, repositories),
        );
        if (repositories.offlineCatalog != null) {
          pending = BoatTrip.fromMap(
            await repositories.offlineCatalog!.saveOffer(
              CatalogResourceType.boatTrips,
              trip.id,
              pending.toMap(),
              imageBytes: imageBytes,
            ),
          );
        } else {
          await repositories.boatTrips.save(pending);
        }
        if (generation != _generation) return;
        _boatTrips = _boatTrips.ready([
          ..._boatTrips.items.where((item) => item.id != pending.id),
          pending,
        ]);
      });

  Future<void> createTrail(Trail trail, {Uint8List? imageBytes}) =>
      _write(() async {
        final generation = _generation;
        final repositories = await _requireRepositories();
        var pending = trail.copyWith(
          syncMetadata: _pendingMetadata(trail.syncMetadata, repositories),
        );
        if (repositories.offlineCatalog != null) {
          pending = Trail.fromMap(
            await repositories.offlineCatalog!.saveOffer(
              CatalogResourceType.trails,
              trail.id,
              pending.toMap(),
              imageBytes: imageBytes,
            ),
          );
        } else {
          await repositories.trails.save(pending);
        }
        if (generation != _generation) return;
        _trails = _trails.ready([
          ..._trails.items.where((item) => item.id != pending.id),
          pending,
        ]);
      });

  Future<void> createCraft(Craft craft, {Uint8List? imageBytes}) => _write(
    () async {
      final generation = _generation;
      final repositories = await _requireRepositories();
      if (repositories.offlineCatalog != null) {
        final pending = Craft.fromMap(
          await repositories.offlineCatalog!.saveOffer(
            CatalogResourceType.crafts,
            craft.id,
            craft.toMap(),
            imageBytes: imageBytes,
          ),
        );
        if (generation != _generation) return;
        _crafts = _crafts.ready([
          ..._crafts.items.where((item) => item.id != pending.id),
          pending,
        ]);
        return;
      }
      final withImage = imageBytes == null
          ? craft
          : craft.copyWith(
              photoPath: await repositories.craftImages.save(
                craft.id,
                imageBytes,
              ),
            );
      final pending = withImage.copyWith(
        syncMetadata: _pendingMetadata(withImage.syncMetadata, repositories),
      );
      await repositories.crafts.save(pending);
      final offlineCatalog = repositories.offlineCatalog;
      final ownerUserId = repositories.ownerUserId;
      if (imageBytes != null && offlineCatalog != null && ownerUserId != null) {
        await offlineCatalog.queuePendingMedia(
          PendingMedia(
            id: createSyncId('craft-media'),
            ownerUserId: ownerUserId,
            resourceType: CatalogResourceType.crafts,
            resourceId: pending.id,
            bytes: imageBytes,
            createdAt: DateTime.now().toUtc(),
          ),
        );
      }
      if (generation != _generation) return;
      _crafts = _crafts.ready([
        ..._crafts.items.where((item) => item.id != pending.id),
        pending,
      ]);
    },
  );

  Future<void> createMeal(Meal meal, {Uint8List? imageBytes}) =>
      _write(() async {
        final generation = _generation;
        final repositories = await _requireRepositories();
        var pending = meal.copyWith(
          syncMetadata: _pendingMetadata(meal.syncMetadata, repositories),
        );
        if (repositories.offlineCatalog != null) {
          pending = Meal.fromMap(
            await repositories.offlineCatalog!.saveOffer(
              CatalogResourceType.meals,
              meal.id,
              pending.toMap(),
              imageBytes: imageBytes,
            ),
          );
        } else {
          await repositories.meals.save(pending);
        }
        if (generation != _generation) return;
        _meals = _meals.ready([
          ..._meals.items.where((item) => item.id != pending.id),
          pending,
        ]);
      });

  Future<void> updateCraftQuantity(String craftId, int value) =>
      _write(() async {
        final generation = _generation;
        final repositories = await _requireRepositories();
        final updated = await repositories.crafts.updateQuantity(
          craftId,
          value < 0 ? 0 : value,
        );
        if (updated == null) {
          return;
        }
        if (generation != _generation) return;
        _crafts = _crafts.ready(
          _crafts.items
              .map((craft) => craft.id == craftId ? updated : craft)
              .toList(growable: false),
        );
      });

  Future<void> updateMealReservations(String mealId, int value) =>
      _write(() async {
        final generation = _generation;
        final current = _meals.items
            .where((meal) => meal.id == mealId)
            .firstOrNull;
        if (current == null) {
          return;
        }
        final repositories = await _requireRepositories();
        final normalized = value.clamp(0, current.maxPortions).toInt();
        final updated = await repositories.meals.updateReservedPortions(
          mealId,
          normalized,
        );
        if (updated == null) {
          return;
        }
        if (generation != _generation) return;
        _meals = _meals.ready(
          _meals.items
              .map((meal) => meal.id == mealId ? updated : meal)
              .toList(growable: false),
        );
      });

  Future<Uint8List?> craftImage(String photoPath) async {
    final repositories = _repositories;
    final image = await repositories?.catalogImages?.read(photoPath);
    if (image != null) return image;
    return repositories?.craftImages.read(photoPath);
  }

  Future<void> rememberPhotoSelection(
    CatalogResourceType type,
    String itemId,
  ) async {
    await (await _requireRepositories()).offlineCatalog?.rememberPhotoSelection(
      type,
      itemId,
    );
  }

  Future<Map<String, dynamic>?> pendingPhotoSelection(
    CatalogResourceType type,
  ) async => (await _requireRepositories()).offlineCatalog
      ?.pendingPhotoSelection(type);

  Future<ProviderCatalogRepositories> _requireRepositories() async {
    if (!_active) throw StateError('A sessão foi encerrada. Entre novamente.');
    return _repositories ??= await _bootstrap();
  }

  CatalogSyncMetadata _pendingMetadata(
    CatalogSyncMetadata metadata,
    ProviderCatalogRepositories repositories,
  ) {
    final owner = repositories.ownerUserId ?? profile?.id;
    if (owner != null &&
        metadata.ownerUserId != null &&
        metadata.ownerUserId != owner) {
      throw StateError('A oferta pertence a outra conta.');
    }
    if (metadata.legacyUnowned) {
      throw StateError('A oferta não tem autoria confirmada.');
    }
    return metadata.copyWith(
      ownerUserId: owner,
      status: CatalogSyncStatus.pending,
      legacyUnowned: false,
    );
  }

  Future<void> _write(Future<void> Function() operation) async {
    if (!_active) throw StateError('A sessão foi encerrada. Entre novamente.');
    final generation = _generation;
    if (_isWriting) {
      throw StateError('Uma gravação já está em andamento.');
    }
    _isWriting = true;
    _operationError = null;
    notifyListeners();
    try {
      await operation();
    } catch (error) {
      if (generation == _generation) _operationError = error;
      rethrow;
    } finally {
      if (!_active) _clearPrivateState();
      _isWriting = false;
      notifyListeners();
    }
  }
}

extension IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
