import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:banzeiro_tour/presentation/provider/state/provider_catalog_controller.dart';
import 'package:banzeiro_tour/presentation/provider/views/boatman_panel_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/provider_catalog_fakes.dart';

void main() {
  testWidgets(
    'provider panel uses cached profile and exposes pending sync state',
    (tester) async {
      final fakes = FakeProviderCatalogRepositories(
        boatTrips: const [
          BoatTrip(
            id: 'trip-1',
            boatName: 'Voadeira',
            origin: 'Manaus',
            destination: 'Tumbira',
            departureTime: '08:30',
            maxCapacity: 8,
            currentBooked: 0,
            pricePerSeat: 90,
            syncMetadata: CatalogSyncMetadata(
              ownerUserId: 'provider-1',
              status: CatalogSyncStatus.pending,
            ),
          ),
        ],
      );
      final controller = ProviderCatalogController.withRepositories(
        fakes.value,
        profile: const AuthenticatedProfile(
          id: 'provider-1',
          name: 'Ana Barqueira',
          email: 'ana@example.test',
          profileType: 'barqueiro',
          serviceDescription: 'Travessias comunitárias',
          verified: false,
        ),
      );
      await controller.initialize();

      await tester.pumpWidget(
        MaterialApp(home: BoatmanPanelPage(controller: controller)),
      );

      expect(find.text('Ana Barqueira'), findsOneWidget);
      expect(find.text('Travessias comunitárias'), findsOneWidget);
      expect(find.text('Homologação pendente'), findsOneWidget);
      expect(find.text('Publicação pendente'), findsOneWidget);

      fakes.boatTripRepository.replace(
        const BoatTrip(
          id: 'trip-1',
          boatName: 'Voadeira',
          origin: 'Manaus',
          destination: 'Tumbira',
          departureTime: '08:30',
          maxCapacity: 8,
          currentBooked: 0,
          pricePerSeat: 90,
          syncMetadata: CatalogSyncMetadata(
            ownerUserId: 'provider-1',
            status: CatalogSyncStatus.synced,
          ),
        ),
      );
      await controller.reload();
      await tester.pump();

      expect(find.text('Sincronizado'), findsOneWidget);
    },
  );
}
