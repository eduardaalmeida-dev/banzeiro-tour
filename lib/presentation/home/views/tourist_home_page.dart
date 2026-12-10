import 'package:flutter/material.dart';

import '../../../core/services/auth_session.dart';
import '../../../data/repositories/locality_repository.dart';
import '../../../data/repositories/offline_sync_repositories.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';
import '../../experience/views/tourist_explore_page.dart';
import '../../offline_sync_scope.dart';
import '../../provider/state/provider_catalog_scope.dart';
import 'tourist_profile_page.dart';

class TouristHomePage extends StatefulWidget {
  const TouristHomePage({
    super.key,
    this.profile,
    this.repository,
    this.localityRepository,
    this.session,
  });
  final AuthenticatedProfile? profile;
  final PublicExperienceRepository? repository;
  final LocalityRepository? localityRepository;
  final AuthSession? session;
  @override
  State<TouristHomePage> createState() => _TouristHomePageState();
}

class _TouristHomePageState extends State<TouristHomePage> {
  TouristNavigationItem _active = TouristNavigationItem.explore;
  AuthenticatedProfile? _profile;
  bool _identityLoading = true;
  bool _initialized = false;
  List<PublicExperience>? _items;
  bool _catalogLoaded = false;
  String? _localityId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _loadIdentity();
  }

  Future<void> _loadIdentity() async {
    final profiles = OfflineSyncScope.maybeOf(context)?.repositories.profiles;
    try {
      final profile = widget.profile ?? await profiles?.readActive();
      if (mounted) {
        setState(() {
          _profile = profile?.profileType == 'turista' ? profile : null;
          _identityLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _identityLoading = false);
    }
  }

  void _summary(List<PublicExperience>? items, String? localityId) {
    if (!mounted) return;
    setState(() {
      _items = items;
      _localityId = localityId;
      _catalogLoaded = true;
    });
  }

  Future<void> _reloadSummary() async {
    final repository =
        widget.repository ??
        OfflineSyncScope.maybeOf(context)?.repositories.publicExperiences;
    if (repository == null) return;
    try {
      _summary(await repository.list(), _localityId);
    } catch (_) {
      _summary(null, _localityId);
    }
  }

  void _select(TouristNavigationItem item) {
    if (item == TouristNavigationItem.explore ||
        item == TouristNavigationItem.profile) {
      setState(() => _active = item);
    } else {
      showFeatureUnavailable(context, item.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cached = ProviderCatalogScope.maybeOf(context)?.profile;
    final profile =
        cached?.profileType == 'turista' &&
            (_profile == null || cached?.id == _profile?.id)
        ? cached
        : _profile;
    return Scaffold(
      body: IndexedStack(
        index: _active == TouristNavigationItem.profile ? 1 : 0,
        children: [
          TouristExplorePage(
            repository: widget.repository,
            localityRepository: widget.localityRepository,
            ownerUserId: widget.profile?.id,
            showNavigation: false,
            onCatalogChanged: _summary,
          ),
          TouristProfilePage(
            profile: profile,
            identityLoading: _identityLoading && profile == null,
            onRetryIdentity: _loadIdentity,
            experiencesLoading: !_catalogLoaded,
            experienceCount: _items
                ?.where((item) => item.matchesLocality(_localityId))
                .map((item) => item.id)
                .toSet()
                .length,
            onRetryExperiences: _reloadSummary,
            session: widget.session,
          ),
        ],
      ),
      bottomNavigationBar: TouristBottomNavigation(
        activeItem: _active,
        onItemSelected: _select,
      ),
    );
  }
}
