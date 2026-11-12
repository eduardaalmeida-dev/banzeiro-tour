import 'package:flutter/material.dart';

import '../../../core/services/api_service.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../experience/views/tourist_explore_page.dart';
import '../../provider/views/artisan_panel_page.dart';
import '../../provider/views/boatman_panel_page.dart';
import '../../provider/views/cook_panel_page.dart';
import '../../provider/views/guide_panel_page.dart';

class RoleLandingPage extends StatelessWidget {
  const RoleLandingPage({super.key, required this.profileType, this.profile});

  final UserProfileType profileType;
  final AuthenticatedProfile? profile;

  @override
  Widget build(BuildContext context) => switch (profileType) {
    UserProfileType.tourist => const TouristExplorePage(),
    UserProfileType.boatman => BoatmanPanelPage(profile: profile),
    UserProfileType.guide => GuidePanelPage(profile: profile),
    UserProfileType.artisan => ArtisanPanelPage(profile: profile),
    UserProfileType.cook => CookPanelPage(profile: profile),
  };
}
