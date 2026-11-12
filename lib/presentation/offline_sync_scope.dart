import 'package:flutter/widgets.dart';

import '../core/services/sync_coordinator.dart';
import '../data/repositories/offline_sync_repositories.dart';

class OfflineSyncScope extends InheritedWidget {
  const OfflineSyncScope({
    super.key,
    required this.repositories,
    required this.coordinator,
    required super.child,
  });

  final OfflineSyncRepositories repositories;
  final SyncCoordinator coordinator;

  static OfflineSyncScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OfflineSyncScope>();

  @override
  bool updateShouldNotify(OfflineSyncScope oldWidget) =>
      repositories != oldWidget.repositories ||
      coordinator != oldWidget.coordinator;
}
