import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/services/auth_session.dart';
import '../../domain/offline_sync/offline_models.dart';
import '../offline_sync_scope.dart';
import '../provider/state/provider_catalog_scope.dart';
import '../provider/state/provider_catalog_controller.dart';
import '../../core/services/remote_catalog_api.dart';
import '../../domain/offline_sync/catalog_remote_client.dart';

/// Makes the account returned by an authentication response the active local
/// account before a role-specific screen is displayed.
Future<bool> activateAuthenticatedSession(
  BuildContext context, {
  required AuthSession session,
  required String token,
  required AuthenticatedProfile profile,
}) => AuthSession.transition(() async {
  final scope = OfflineSyncScope.maybeOf(context);
  if (scope == null) {
    await session.saveToken(token);
    return false;
  }

  // An operation already in progress belongs to the token that was active
  // before this authentication response. Let it finish before replacing it.
  await scope.coordinator.waitForIdle();
  await session.saveToken(token);
  await scope.coordinator.activateAuthenticatedProfile(profile);
  unawaited(scope.coordinator.retryNow());
  return true;
});

Future<void> endAuthenticatedSession(
  BuildContext context, {
  AuthSession? session,
  ProviderCatalogController? providerController,
}) {
  final scope = OfflineSyncScope.maybeOf(context);
  final controller =
      providerController ?? ProviderCatalogScope.maybeOf(context);
  final activeSession = session ?? scope?.coordinator.session ?? AuthSession();
  return AuthSession.transition(() async {
    scope?.coordinator.suspendSession();
    activeSession.blockPrivateAccess();
    controller?.deactivateProfile();
    final token = await activeSession.captureTokenForLogout();
    await scope?.coordinator.markLogoutStarted();
    await activeSession.finishLogout();
    await scope?.coordinator.clearActiveSession();
    if (token != null) {
      final remote = scope?.coordinator.remote;
      final revoker = remote is SessionRemoteClient
          ? remote as SessionRemoteClient
          : RemoteCatalogApi(session: activeSession);
      unawaited(revoker.revokeToken(token).catchError((Object _) {}));
    }
  });
}
