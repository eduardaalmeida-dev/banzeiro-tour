import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:banzeiro_tour/data/repositories/locality_repository.dart';
import 'package:banzeiro_tour/presentation/locality_selector.dart';

void main() {
  late LocalityRepository repository;
  late String manifest;
  setUp(() async {
    manifest = await File('assets/data/tourist_localities.v1.json')
        .readAsString();
    repository = LocalityRepository(loadBundled: () async => manifest);
    await repository.initialize();
  });
  tearDown(() => repository.dispose());

  testWidgets('typed unknown text never becomes a selected locality', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: form,
            child: LocalitySelectField(
              repository: repository,
              onChanged: (value) => selected = value.id,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isFalse);
    await tester.tap(find.byKey(const Key('locality-select-open')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('locality-search')),
      'localidade inventada',
    );
    await tester.pumpAndSettle();
    expect(find.text('Localidade não encontrada na base.'), findsOneWidget);
    expect(selected, isNull);
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isFalse);
  });

  testWidgets(
    'inactive historical selection remains visible but requires a new active selection',
    (tester) async {
      final update = jsonDecode(manifest) as Map<String, dynamic>;
      update['version'] = 2;
      (update['data'] as List).firstWhere(
        (row) => row['id'] == 'am-iranduba-tumbira',
      )['active'] = false;
      await tester.runAsync(() => repository.acceptSnapshot(update));
      final form = GlobalKey<FormState>();
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: LocalitySelectField(
                repository: repository,
                value: 'am-iranduba-tumbira',
                onChanged: (value) => selected = value.id,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('(indisponível)'), findsOneWidget);
      expect(form.currentState!.validate(), isFalse);
      await tester.tap(find.byKey(const Key('locality-select-open')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('locality-search')), 'sahu');
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('locality-option-am-iranduba-sahu-ape')),
      );
      await tester.pumpAndSettle();
      expect(selected, 'am-iranduba-sahu-ape');
      expect(form.currentState!.validate(), isTrue);
    },
  );
}
