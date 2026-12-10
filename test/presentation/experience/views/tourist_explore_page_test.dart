import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/presentation/experience/views/tourist_explore_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'filters cached public experiences by category and provider name',
    (tester) async {
      final repository = _FakePublicExperienceRepository(_experiences);
      await tester.pumpWidget(
        MaterialApp(home: TouristExplorePage(repository: repository)),
      );
      await tester.pump();

      expect(find.text('Travessia Manaus → Tumbira'), findsOneWidget);

      await tester.tap(find.byKey(const Key('category-trails')));
      await tester.pump();
      expect(find.text('Trilha da Samaúma'), findsOneWidget);
      expect(find.text('Travessia Manaus → Tumbira'), findsNothing);

      await tester.enterText(find.byKey(const Key('explore-search')), 'MARCOS');
      await tester.pump();
      expect(find.text('Trilha da Samaúma'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('explore-search')),
        'inexistente',
      );
      await tester.pump();
      expect(
        find.textContaining('Nenhuma experiência pública'),
        findsOneWidget,
      );
    },
  );

  testWidgets('keeps public projections offline and exposes manual refresh', (
    tester,
  ) async {
    final repository = _FakePublicExperienceRepository(_experiences);
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: TouristExplorePage(
          repository: repository,
          onRefresh: () async => refreshes++,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Todas as localidades'), findsOneWidget);
    expect(find.text('Ana Barqueira'), findsOneWidget);
    expect(find.text('R\$ 90,00 por participante'), findsOneWidget);
    expect(find.byKey(const Key('explore-cache-status')), findsOneWidget);
    expect(find.text('ana@example.test'), findsNothing);

    await tester.tap(find.byKey(const Key('explore-refresh')));
    await tester.pump();
    expect(refreshes, 1);
    expect(find.text('Atualizado'), findsOneWidget);
  });

  testWidgets(
    'remains usable on compact and wide screens with no cached data',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: TouristExplorePage(
            repository: _FakePublicExperienceRepository([]),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester
            .widget<ListView>(find.byKey(const Key('explore-category-list')))
            .scrollDirection,
        Axis.horizontal,
      );
      await tester.drag(
        find.byKey(const Key('explore-category-list')),
        const Offset(-180, 0),
      );
      await tester.pump();
      expect(
        find.textContaining('Nenhuma experiência pública'),
        findsOneWidget,
      );
    },
  );
}

const _experiences = [
  PublicExperience(
    id: 'boats:trip-1',
    category: 'boats',
    title: 'Travessia Manaus → Tumbira',
    providerName: 'Ana Barqueira',
    description: 'Travessia comunitária',
    price: 90,
    priceUnit: 'por participante',
  ),
  PublicExperience(
    id: 'trails:trail-1',
    category: 'trails',
    title: 'Trilha da Samaúma',
    providerName: 'Marcos Guia',
    availability: 'até 8 pessoas',
  ),
];

class _FakePublicExperienceRepository implements PublicExperienceRepository {
  _FakePublicExperienceRepository(this._values);

  final List<PublicExperience> _values;

  @override
  Future<List<PublicExperience>> list({
    String? category,
    String? query,
  }) async => _values;

  @override
  Future<void> savePage(Iterable<PublicExperience> experiences) async {}
}
