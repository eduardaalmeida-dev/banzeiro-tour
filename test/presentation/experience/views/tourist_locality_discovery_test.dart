import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:banzeiro_tour/data/repositories/locality_repository.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/presentation/experience/views/tourist_explore_page.dart';

const _tumbira = PublicExperience(
  id: 'trails:one',
  category: 'trails',
  title: 'Trilha de Tumbira',
  providerName: 'Guia',
  localityId: 'am-iranduba-tumbira',
  municipalityId: 'am-iranduba',
);
const _sahu = PublicExperience(
  id: 'food:one',
  category: 'food',
  title: 'Refeição Sahu-Apé',
  providerName: 'Cozinheira',
  localityId: 'am-iranduba-sahu-ape',
  municipalityId: 'am-iranduba',
);
const _manaus = PublicExperience(
  id: 'trails:manaus',
  category: 'trails',
  title: 'Trilha Manaus',
  providerName: 'Guia',
  localityId: 'am-manaus',
);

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
  testWidgets(
    'community, municipality and empty fixed destination filter saved offers by ID',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TouristExplorePage(
            localityRepository: localities,
            repository: _Repository([_tumbira, _sahu, _manaus]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _choose(tester, 'tumbira', 'am-iranduba-tumbira');
      expect(find.text('Trilha de Tumbira'), findsOneWidget);
      expect(find.text('Refeição Sahu-Apé'), findsNothing);
      await _choose(tester, 'iranduba', 'am-iranduba');
      expect(find.text('Trilha de Tumbira'), findsOneWidget);
      expect(find.text('Refeição Sahu-Apé'), findsOneWidget);
      expect(find.text('Trilha Manaus'), findsNothing);
      await _choose(tester, 'tefe', 'am-tefe');
      expect(find.text('Tefé, AM'), findsOneWidget);
      expect(find.textContaining('Nenhuma experiência'), findsOneWidget);
      expect(await localities.selection('public'), 'am-tefe');
    },
  );
  testWidgets(
    'late refresh for an earlier destination cannot replace the current list',
    (tester) async {
      final pending = [Completer<void>(), Completer<void>()];
      final repository = _Repository([_tumbira, _manaus]);
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TouristExplorePage(
            localityRepository: localities,
            repository: repository,
            onRefresh: () async {
              final index = calls++;
              await pending[index].future;
              repository.items = index == 0
                  ? [_tumbira]
                  : [
                      const PublicExperience(
                        id: 'trails:new',
                        category: 'trails',
                        title: 'Manaus atualizada',
                        providerName: 'Guia',
                        localityId: 'am-manaus',
                      ),
                    ];
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _choose(tester, 'tumbira', 'am-iranduba-tumbira', settle: false);
      await _choose(tester, 'manaus', 'am-manaus', settle: false);
      expect(calls, 2);
      pending[1].complete();
      await tester.pumpAndSettle();
      expect(find.text('Manaus atualizada'), findsOneWidget);
      pending[0].complete();
      await tester.pumpAndSettle();
      expect(find.text('Manaus, AM'), findsOneWidget);
      expect(find.text('Manaus atualizada'), findsOneWidget);
      expect(find.text('Trilha de Tumbira'), findsNothing);
    },
  );
}

Future<void> _choose(
  WidgetTester tester,
  String query,
  String id, {
  bool settle = true,
}) async {
  Future<void> frame() => settle
      ? tester.pumpAndSettle()
      : tester.pump(const Duration(milliseconds: 350));
  await tester.tap(find.byKey(const Key('explore-select-locality')));
  await frame();
  await tester.enterText(find.byKey(const Key('locality-search')), query);
  await frame();
  final option = find.byKey(Key('locality-option-$id'));
  await tester.scrollUntilVisible(
    option,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(option);
  await frame();
}

class _Repository implements PublicExperienceRepository {
  _Repository(this.items);
  List<PublicExperience> items;
  @override
  Future<List<PublicExperience>> list({
    String? category,
    String? query,
  }) async => items;
  @override
  Future<void> savePage(Iterable<PublicExperience> experiences) async {}
}
