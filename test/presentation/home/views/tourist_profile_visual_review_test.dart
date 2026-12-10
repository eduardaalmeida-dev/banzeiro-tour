import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:banzeiro_tour/core/theme/app_visual_identity.dart';
import 'package:banzeiro_tour/data/repositories/locality_repository.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/presentation/dashboard/widgets/dashboard_widgets.dart';
import 'package:banzeiro_tour/presentation/home/views/tourist_profile_page.dart';
import 'package:banzeiro_tour/presentation/locality_selector.dart';

void main() {
  testWidgets(
    'renders reference profile and reachable logout with enlarged text for visual review',
    (tester) async {
      const key = Key('visual-profile');
      final font = File(
        '${Platform.environment['WINDIR'] ?? 'C:/Windows'}/Fonts/segoeui.ttf',
      );
      if (await tester.runAsync(font.exists) == true) {
        final bytes = await tester.runAsync(font.readAsBytes);
        await tester.runAsync(
          () => (FontLoader(
            'ReviewSans',
          )..addFont(Future.value(ByteData.sublistView(bytes!)))).load(),
        );
      }
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final icons = await tester.runAsync(
        () =>
            File('build/unit_test_assets/fonts/MaterialIcons-Regular.otf')
                .readAsBytes(),
      );
      await tester.runAsync(
        () => (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons!)))).load(),
      );
      for (final variant in [
        (const Size(360, 800), 1.0, 'tourist-profile'),
        (const Size(320, 640), 1.6, 'tourist-profile-large-text'),
      ]) {
        await tester.binding.setSurfaceSize(variant.$1);
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppVisualIdentity.theme.copyWith(
                textTheme: AppVisualIdentity.theme.textTheme.apply(
                  fontFamily: 'ReviewSans',
                ),
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(variant.$2)),
                child: child!,
              ),
              home: Scaffold(
                body: const TouristProfilePage(
                  profile: AuthenticatedProfile(
                    id: 'review',
                    name: 'Turista Ecoturista',
                    email: 'review@example.test',
                    profileType: 'turista',
                  ),
                  experienceCount: 4,
                ),
                bottomNavigationBar: TouristBottomNavigation(
                  activeItem: TouristNavigationItem.profile,
                  onItemSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (variant.$2 > 1) {
          await tester.ensureVisible(find.byKey(const Key('logout-button')));
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        final image = await tester.runAsync(
          () => boundary.toImage(pixelRatio: 1),
        );
        final bytes = await tester.runAsync(
          () => image!.toByteData(format: ui.ImageByteFormat.png),
        );
        await tester.runAsync(() async {
          await Directory('output/review').create(recursive: true);
          await File('output/review/${variant.$3}.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
        });
        image!.dispose();
      }
      final manifest = await tester.runAsync(
        () => File('assets/data/tourist_localities.v1.json').readAsString(),
      );
      final repository = (await tester.runAsync(() async {
        final value = LocalityRepository(loadBundled: () async => manifest!);
        await value.initialize();
        return value;
      }))!;
      addTearDown(repository.dispose);
      for (final scale in [1.0, 1.6]) {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppVisualIdentity.theme.copyWith(
                textTheme: AppVisualIdentity.theme.textTheme.apply(
                  fontFamily: 'ReviewSans',
                ),
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(20),
                  child: LocalitySelectField(
                    repository: repository,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('locality-select-open')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('locality-search')),
          'tupe',
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        final image = await tester.runAsync(
          () => boundary.toImage(pixelRatio: 1),
        );
        final bytes = await tester.runAsync(
          () => image!.toByteData(format: ui.ImageByteFormat.png),
        );
        await tester.runAsync(() async {
          await File(
            'output/review/locality-selector-${scale == 1 ? 'normal' : 'large-text'}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        });
        image!.dispose();
        await tester.tap(find.byTooltip('Fechar'));
        await tester.pumpAndSettle();
      }
    },
  );
}
