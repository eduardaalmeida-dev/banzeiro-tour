import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/services/auth_session.dart';
import '../../domain/offline_sync/offline_models.dart';
import '../offline_sync_scope.dart';

/// Makes the account returned by an authentication response the active local
/// account before a role-specific screen is displayed.
Future<bool> activateAuthenticatedSession(
  BuildContext context, {
  required AuthSession session,
  required String token,
  required AuthenticatedProfile profile,
}) async {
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
}
