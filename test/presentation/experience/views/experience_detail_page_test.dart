import 'dart:io';

import 'package:banzeiro_tour/core/services/sync_coordinator.dart';
import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/catalog_remote_client.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/presentation/auth/views/login_view.dart';
import 'package:banzeiro_tour/presentation/experience/views/experience_detail_page.dart';
import 'package:banzeiro_tour/presentation/experience/views/tourist_explore_page.dart';
import 'package:banzeiro_tour/presentation/experience/widgets/public_experience_image.dart';
import 'package:banzeiro_tour/presentation/offline_sync_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/offer_test_data.dart';

void main() {
  late Directory directory;
  late LocalDatabase database;
  late OfflineSyncRepositories repositories;
  late _NoNetwork remote;
  late SyncCoordinator coordinator;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('detail-widgets-');
    database = await LocalDatabase.initialize(storagePath: directory.path);
    repositories = OfflineSyncRepositories.fromDatabase(database);
    await repositories.localities!.initialize();
    remote = _NoNetwork();
    coordinator = SyncCoordinator(
      remote: remote,
      repositories: repositories,
      dispatcher: SyncDispatcher(
        database: database,
        outbox: repositories.outbox,
        pendingMedia: repositories.pendingMedia,
        remote: remote,
      ),
      puller: SyncPuller(
        database: database,
        repositories: repositories,
        remote: remote,
      ),
    );
  });
  tearDown(() async {
    await database.close();
    await directory.delete(recursive: true);
  });
  Widget app(Widget home, {double textScale = 1}) => OfflineSyncScope(
    repositories: repositories,
    coordinator: coordinator,
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );

  for (final category in ['boats', 'trails', 'crafts', 'food']) {
    testWidgets(
      '$category details use cached real data and schedule creates nothing',
      (tester) async {
        final item = _item(category);
        await tester.runAsync(() async {
          await repositories.publicExperiences.savePage([item]);
          await repositories.publicImages!.save(item.id, 'image', offerPng);
        });
        await tester.pumpWidget(app(ExperienceDetailPage(publicId: item.id)));
        await tester.pumpAndSettle();
        expect(find.text(item.title), findsOneWidget);
        expect(find.text('Tumbira real'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        expect(find.text('R\$ 85,00 por pessoa'), findsNWidgets(2));
        await tester.scrollUntilVisible(
          find.byKey(const Key('detail-description')),
          250,
          scrollable: find.byType(Scrollable),
        );
        expect(find.text('Descrição real da oferta $category'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Ana real'),
          250,
          scrollable: find.byType(Scrollable),
        );
        expect(find.text('Ana real'), findsOneWidget);
        expect(
          find.textContaining('podem estar desatualizados'),
          findsOneWidget,
        );
        expect(find.text('Prestador verificado'), findsNothing);
        expect(find.textContaining('PRIVATE'), findsNothing);
        final before = database.syncOutbox.toMap();
        await tester.tap(find.byKey(const Key('detail-schedule')));
        await tester.pump();
        expect(
          find.text(
            'Agendamento ainda não disponível. Nenhuma reserva foi criada.',
          ),
          findsOneWidget,
        );
        expect(database.syncOutbox.toMap(), before);
        expect(database.pendingMedia.isEmpty, isTrue);
        expect(remote.calls, 0);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('missing identity and old trail data have honest fallbacks', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const ExperienceDetailPage(publicId: 'unknown')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Oferta não disponível no conteúdo salvo'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('detail-schedule')), findsNothing);
    await tester.pumpWidget(
      app(
        const ExperienceDetailPage(
          key: Key('legacy'),
          publicId: 'legacy',
          initialExperience: PublicExperience(
            id: 'legacy',
            category: 'trails',
            title: 'Trilha antiga',
            providerName: 'Guia real',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Preço não informado'), findsNWidgets(2));
    expect(find.text('Comunidade/localidade não informada'), findsOneWidget);
    expect(find.byIcon(Icons.landscape_outlined), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('detail-description')),
      250,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Descrição não informada'), findsOneWidget);
    expect(remote.calls, 0);
  });
  testWidgets('small screen with enlarged long text remains usable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final item = PublicExperience(
      id: 'long',
      category: 'crafts',
      title: 'Título longo ' * 25,
      providerName: 'Prestador real ' * 10,
      description: 'Descrição completa ' * 100,
      community: 'Comunidade ' * 20,
      details: {'raw_material': 'Material ' * 30, 'quantity': 3},
    );
    await tester.pumpWidget(
      app(
        ExperienceDetailPage(publicId: item.id, initialExperience: item),
        textScale: 2,
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('experience-detail-scroll')),
      const Offset(0, -500),
    );
    await tester.pump();
    expect(
      find.byKey(const Key('detail-schedule')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'public image updates when background bytes arrive and tolerates invalid bytes',
    (tester) async {
      final item = _item('boats');
      await tester.pumpWidget(
        app(Scaffold(body: PublicExperienceImage(experience: item))),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.landscape_outlined), findsOneWidget);
      await tester.runAsync(
        () => repositories.publicImages!.save(item.id, 'image', offerPng),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);
      await tester.runAsync(
        () => repositories.publicImages!.save(
          item.id,
          'image',
          offerPng.sublist(0, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.landscape_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('back preserves search, filter and list scroll without network', (
    tester,
  ) async {
    final items = List.generate(
      12,
      (index) => PublicExperience(
        id: 'trail-$index',
        category: 'trails',
        title: 'Trilha $index',
        providerName: 'Guia $index',
        community: 'Tumbira',
      ),
    );
    await tester.runAsync(() => repositories.publicExperiences.savePage(items));
    await tester.pumpWidget(
      app(
        TouristExplorePage(
          onRefresh: () async {
            await repositories.publicExperiences.savePage(const [
              PublicExperience(
                id: 'trail-extra',
                category: 'trails',
                title: 'Trilha extra carregada',
                providerName: 'Outro guia',
              ),
            ]);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-trails')));
    await tester.enterText(find.byKey(const Key('explore-search')), 'Trilha');
    final list = find.byKey(const PageStorageKey('tourist-public-list'));
    await tester.drag(list, const Offset(0, -600));
    await tester.pumpAndSettle();
    final scrollable = find.descendant(
      of: list,
      matching: find.byType(Scrollable),
    );
    final more = find.byKey(const Key('explore-load-more'));
    await tester.scrollUntilVisible(more, 350, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(more);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    final card = find.byKey(const Key('experience-trail-extra'));
    await tester.scrollUntilVisible(card, 150, scrollable: scrollable);
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scrollable).position.pixels;
    await tester.tapAt(tester.getTopLeft(card) + const Offset(40, 40));
    await tester.pumpAndSettle();
    expect(find.byType(ExperienceDetailPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('explore-search')))
          .controller!
          .text,
      'Trilha',
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('category-trails')))
          .selected,
      isTrue,
    );
    expect(tester.state<ScrollableState>(scrollable).position.pixels, offset);
    await tester.tapAt(tester.getTopLeft(card) + const Offset(40, 40));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(scrollable).position.pixels, offset);
    expect(find.byKey(const Key('experience-trail-extra')), findsOneWidget);
    expect(remote.calls, 0);
  });
  testWidgets(
    'login hides the saved catalog shortcut even when public data is cached',
    (tester) async {
      await tester.runAsync(
        () => repositories.publicExperiences.savePage([_item('trails')]),
      );
      await tester.pumpWidget(app(const LoginView()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-public-cache')), findsNothing);
      expect(find.text('Consultar catálogo salvo'), findsNothing);
      expect(
        find.text('Nenhum catálogo salvo para consulta offline.'),
        findsNothing,
      );
      expect(find.byType(TouristExplorePage), findsNothing);
      expect(await repositories.publicExperiences.list(), hasLength(1));
      expect(await repositories.profiles.readActive(), isNull);
      expect(database.syncOutbox.isEmpty, isTrue);
      expect(remote.calls, 0);
      expect(find.byType(LoginView), findsOneWidget);
    },
  );
}

PublicExperience _item(String category) => PublicExperience(
  id: '$category:public',
  category: category,
  title: 'Oferta real $category',
  providerName: 'Ana real',
  description: 'Descrição real da oferta $category',
  community: 'Tumbira real',
  price: 85,
  priceUnit: 'por pessoa',
  imageRevision: 'image',
  cachedAt: DateTime.utc(2026, 12, 9),
  details: {
    'boat_name': 'Voadeira',
    'origin': 'Manaus',
    'destination': 'Tumbira',
    'departure_time': '08:30',
    'max_capacity': 8,
    'duration': '2h',
    'level': 'Moderada',
    'max_people': 8,
    'raw_material': 'Sementes',
    'quantity': 3,
    'meal_type': 'Almoço',
    'dish_name': 'Peixe',
    'time_window': '12h–14h',
    'max_portions': 10,
    'gps_coordinates': 'PRIVATE',
  },
);

class _NoNetwork implements CatalogRemoteClient {
  int calls = 0;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls++;
    throw StateError('No network allowed');
  }
}
