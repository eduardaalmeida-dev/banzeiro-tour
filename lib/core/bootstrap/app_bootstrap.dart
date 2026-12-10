import '../../data/local/local_database.dart';
import '../../data/repositories/offline_sync_repositories.dart';
import '../../data/repositories/provider_catalog_repositories.dart';
import '../services/auth_session.dart';
import '../services/remote_catalog_api.dart';
import '../services/sync_coordinator.dart';
import '../services/sync_dispatcher.dart';
import '../services/sync_puller.dart';

class AppServices {
  const AppServices({
    required this.providerCatalogRepositories,
    required this.offlineRepositories,
    required this.providerRepositoriesForOwner,
    required this.syncCoordinator,
  });

  final ProviderCatalogRepositories providerCatalogRepositories;
  final OfflineSyncRepositories offlineRepositories;
  final ProviderCatalogRepositories Function(String ownerUserId)
  providerRepositoriesForOwner;
  final SyncCoordinator syncCoordinator;
}

abstract final class AppBootstrap {
  static Future<AppServices> initialize() async {
    final database = await LocalDatabase.initialize();
    final providerCatalogRepositories =
        ProviderCatalogRepositories.fromDatabase(database);
    final offlineRepositories = OfflineSyncRepositories.fromDatabase(database);
    await offlineRepositories.localities!.initialize();
    final session = AuthSession();
    final remote = RemoteCatalogApi(session: session);
    final dispatcher = SyncDispatcher(
      database: database,
      outbox: offlineRepositories.outbox,
      pendingMedia: offlineRepositories.pendingMedia,
      remote: remote,
    );
    final puller = SyncPuller(
      database: database,
      repositories: offlineRepositories,
      remote: remote,
    );
    return AppServices(
      providerCatalogRepositories: providerCatalogRepositories,
      offlineRepositories: offlineRepositories,
      providerRepositoriesForOwner: (ownerUserId) =>
          ProviderCatalogRepositories.fromDatabase(
            database,
            ownerUserId: ownerUserId,
          ),
      syncCoordinator: SyncCoordinator(
        session: session,
        remote: remote,
        repositories: offlineRepositories,
        dispatcher: dispatcher,
        puller: puller,
      ),
    );
  }

  static Future<ProviderCatalogRepositories>
  providerCatalogRepositories() async {
    final database = await LocalDatabase.initialize();
    return ProviderCatalogRepositories.fromDatabase(database);
  }
}
