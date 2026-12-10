import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> selectTumbira(WidgetTester tester) async {
  final open = find.byKey(const Key('locality-select-open'));
  await tester.ensureVisible(open);
  await tester.pumpAndSettle();
  await tester.tap(open);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('locality-search')), 'tumbira');
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const Key('locality-option-am-iranduba-tumbira')),
  );
  await tester.pumpAndSettle();
}
