import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:banzeiro_tour/core/services/auth_session.dart';
import 'package:banzeiro_tour/core/theme/app_visual_identity.dart';
import 'package:banzeiro_tour/data/repositories/locality_repository.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/presentation/home/views/tourist_home_page.dart';
import 'package:banzeiro_tour/presentation/auth/views/login_view.dart';

void main() {
  late LocalityRepository localities;
  setUp(() async {
    localities = LocalityRepository(
      loadBundled: () =>
          File('assets/data/tourist_localities.v1.json').readAsString(),
    );
    await localities.initialize();
  });
  tearDown(() => localities.dispose());
  const profile = AuthenticatedProfile(
    id: 'tourist',
    name: 'Maria Turista',
    email: 'maria@test',
    profileType: 'turista',
    verified: true,
  );
  const items = [
    PublicExperience(
      id: 'trails:one',
      category: 'trails',
      title: 'Trilha real',
      providerName: 'Guia',
      localityId: 'am-iranduba-tumbira',
      municipalityId: 'am-iranduba',
    ),
    PublicExperience(
      id: 'food:one',
      category: 'food',
      title: 'Almoço real',
      providerName: 'Cozinheira',
      localityId: 'am-iranduba-sahu-ape',
      municipalityId: 'am-iranduba',
    ),
    PublicExperience(
      id: 'trails:two',
      category: 'trails',
      title: 'Trilha em Manaus',
      providerName: 'Outro guia',
      localityId: 'am-manaus',
    ),
  ];

  testWidgets(
    'profile uses real identity and geographic cached count while explore keeps search and category',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppVisualIdentity.theme,
          home: TouristHomePage(
            profile: profile,
            repository: _PublicRepository(items),
            localityRepository: localities,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explore-select-locality')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('locality-search')),
        'iranduba',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('locality-option-am-iranduba')));
      await tester.pumpAndSettle();
      expect(find.text('Trilha em Manaus'), findsNothing);
      await tester.tap(find.byKey(const Key('category-trails')));
      await tester.enterText(find.byKey(const Key('explore-search')), 'real');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('tourist-nav-profile')));
      await tester.pumpAndSettle();
      expect(find.text('Maria Turista'), findsOneWidget);
      expect(find.text('Cadastur Verificado'), findsNothing);
      expect(find.text('Em breve'), findsNWidgets(2));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('profile-experience-count')))
            .data,
        '2',
      );
      await tester.ensureVisible(find.text('Meus Vouchers'));
      await tester.tap(find.text('Meus Vouchers'));
      await tester.pump();
      expect(
        find.textContaining('Vouchers estará disponível em breve'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('tourist-nav-explore')));
      await tester.pump();
      expect(find.text('Iranduba, AM'), findsOneWidget);
      expect(find.text('Trilha real'), findsOneWidget);
      expect(find.text('Almoço real'), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('explore-search')))
            .controller!
            .text,
        'real',
      );
      expect(await localities.selection('tourist'), 'am-iranduba');
    },
  );

  testWidgets(
    'tourist logout removes token and authenticated routes without requiring network',
    (tester) async {
      final session = AuthSession(storage: _Storage());
      await session.saveToken('token');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppVisualIdentity.theme,
          home: TouristHomePage(
            profile: profile,
            repository: _PublicRepository(items),
            localityRepository: localities,
            session: session,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tourist-nav-profile')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('logout-button')));
      await tester.tap(find.byKey(const Key('logout-button')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginView), findsOneWidget);
      expect(find.byType(TouristHomePage), findsNothing);
      expect(await session.readToken(), isNull);
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
        isFalse,
      );
    },
  );

  testWidgets(
    'profile and selector remain usable at narrow width and enlarged text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppVisualIdentity.theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: TouristHomePage(
            profile: profile,
            repository: _PublicRepository(items),
            localityRepository: localities,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tourist-nav-profile')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('logout-button')));
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('tourist-nav-explore')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('explore-select-locality')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('locality-search')),
        'nao existe',
      );
      await tester.pumpAndSettle();
      expect(find.text('Localidade não encontrada na base.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _PublicRepository implements PublicExperienceRepository {
  _PublicRepository(this.items);
  final List<PublicExperience> items;
  @override
  Future<List<PublicExperience>> list({
    String? category,
    String? query,
  }) async => items;
  @override
  Future<void> savePage(Iterable<PublicExperience> experiences) async {}
}

class _Storage implements KeyValueStorage {
  final values = <String, String>{};
  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}
