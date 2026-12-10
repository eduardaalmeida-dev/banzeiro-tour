import 'dart:async';

import 'package:flutter/material.dart';

import 'core/bootstrap/app_bootstrap.dart';
import 'core/services/sync_coordinator.dart';
import 'core/theme/app_visual_identity.dart';
import 'data/repositories/offline_sync_repositories.dart';
import 'presentation/auth/views/login_view.dart';
import 'presentation/offline_sync_scope.dart';
import 'presentation/provider/state/provider_catalog_controller.dart';
import 'presentation/provider/state/provider_catalog_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppBootstrap.initialize();
  final catalogController = ProviderCatalogController.withRepositories(
    services.providerCatalogRepositories,
  );
  await catalogController.initialize();
  services.syncCoordinator.onProfile = (profile) =>
      catalogController.activateProfile(
        profile,
        services.providerRepositoriesForOwner(profile.id),
      );
  services.syncCoordinator.onSynchronized = catalogController.reload;
  services.syncCoordinator.onSignedOut = () async =>
      catalogController.deactivateProfile();
  await services.syncCoordinator.restoreCachedProfile();
  SyncLifecycleObserver(services.syncCoordinator).install();
  unawaited(services.syncCoordinator.initialize());
  runApp(
    BanzeiroTourApp(
      catalogController: catalogController,
      offlineRepositories: services.offlineRepositories,
      syncCoordinator: services.syncCoordinator,
    ),
  );
}

class BanzeiroTourApp extends StatelessWidget {
  const BanzeiroTourApp({
    super.key,
    required this.catalogController,
    this.offlineRepositories,
    this.syncCoordinator,
  });

  final ProviderCatalogController catalogController;
  final OfflineSyncRepositories? offlineRepositories;
  final SyncCoordinator? syncCoordinator;

  @override
  Widget build(BuildContext context) {
    final application = MaterialApp(
      title: 'Banzeiro Tour',
      debugShowCheckedModeBanner: false,
      theme: AppVisualIdentity.theme,
      home: const LoginView(),
    );
    final scopedApplication =
        offlineRepositories == null || syncCoordinator == null
        ? application
        : OfflineSyncScope(
            repositories: offlineRepositories!,
            coordinator: syncCoordinator!,
            child: application,
          );
    return ProviderCatalogScope(
      controller: catalogController,
      child: scopedApplication,
    );
  }
}
