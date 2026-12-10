import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:banzeiro_tour/core/services/api_service.dart';
import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/presentation/auth/views/login_view.dart';
import 'package:banzeiro_tour/presentation/home/views/role_landing_page.dart';
import 'package:banzeiro_tour/presentation/provider/state/provider_catalog_controller.dart';
import 'package:banzeiro_tour/presentation/provider/state/provider_catalog_scope.dart';

import '../../../support/provider_catalog_fakes.dart';

void main() {
  for (final role in UserProfileType.values.where((role) => role.isProvider)) {
    testWidgets(
      '${role.label} has logout after panel content and clears authenticated navigation',
      (tester) async {
        FlutterSecureStorage.setMockInitialValues({
          'banzeiro_auth_token': 'review-token',
        });
        final profile = AuthenticatedProfile(
          id: 'owner',
          name: 'Prestador real',
          email: 'owner@test',
          profileType: role.apiValue,
        );
        final controller = ProviderCatalogController.withRepositories(
          FakeProviderCatalogRepositories().value,
          profile: profile,
        );
        await controller.initialize();
        await tester.pumpWidget(
          ProviderCatalogScope(
            controller: controller,
            child: MaterialApp(
              home: RoleLandingPage(profileType: role, profile: profile),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.byKey(const Key('logout-button'));
        await tester.scrollUntilVisible(
          button,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(LoginView), findsOneWidget);
        expect(find.byType(RoleLandingPage), findsNothing);
        expect(controller.profile, isNull);
        expect(await AuthSession().readToken(), isNull);
        expect(
          tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
          isFalse,
        );
        controller.dispose();
      },
    );
  }
}
