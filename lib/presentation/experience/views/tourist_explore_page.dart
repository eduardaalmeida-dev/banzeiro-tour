import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_visual_identity.dart';
import '../../../data/repositories/offline_sync_repositories.dart';
import '../../../data/repositories/locality_repository.dart';
import '../../../core/services/sync_puller.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../dashboard/models/dashboard_models.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';
import '../../offline_sync_scope.dart';
import '../../locality_selector.dart';
import 'experience_detail_page.dart';
import '../widgets/public_experience_image.dart';

class TouristExplorePage extends StatefulWidget {
  const TouristExplorePage({
    super.key,
    this.repository,
    this.onRefresh,
    this.readOnly = false,
    this.showNavigation = true,
    this.ownerUserId,
    this.localityRepository,
    this.onCatalogChanged,
  });

  final PublicExperienceRepository? repository;
  final Future<void> Function()? onRefresh;
  final bool readOnly;
  final bool showNavigation;
  final String? ownerUserId;
  final LocalityRepository? localityRepository;
  final void Function(List<PublicExperience>? items, String? localityId)?
  onCatalogChanged;

  @override
  State<TouristExplorePage> createState() => _TouristExplorePageState();
}

class _TouristExplorePageState extends State<TouristExplorePage> {
  ExperienceCategory _activeCategory = ExperienceCategory.all;
  String _query = '';
  bool _loading = true;
  bool _refreshing = false;
  bool _stale = true;
  bool _canLoadMore = false;
  List<PublicExperience> _experiences = const [];
  final _scrollController = ScrollController();
  LocalityRepository? _localities;
  String? _localityId;
  String _owner = 'public';
  bool _initialized = false;
  Object? _loadError;
  int _generation = 0;
  Timer? _searchTimer;

  @override
  void dispose() {
    _scrollController.dispose();
    _localities?.removeListener(_referenceUpdated);
    _searchTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _localities =
          widget.localityRepository ??
          OfflineSyncScope.maybeOf(context)?.repositories.localities ??
          LocalityRepository.bundled;
      _localities!.addListener(_referenceUpdated);
      _initialize();
    }
  }

  Future<void> _initialize() async {
    try {
      final profiles = OfflineSyncScope.maybeOf(context)?.repositories.profiles;
      _owner =
          widget.ownerUserId ?? (await profiles?.readActive())?.id ?? 'public';
      await _localities!.initialize();
      _localityId = await _localities!.selection(_owner);
      if (!mounted) return;
      await _loadCachedExperiences();
      if (_localityId != null && mounted) unawaited(_refresh());
    } catch (error) {
      if (mounted) {
        setState(() {
          _loadError = error;
          _loading = false;
        });
        _publish();
      }
    }
  }

  void _referenceUpdated() {
    if (!mounted) return;
    if (_localityId != null && _localities!.find(_localityId)?.active != true) {
      setState(() {
        _localityId = null;
        _generation++;
      });
      unawaited(_localities!.select(_owner, null));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A localidade escolhida está indisponível. Mostrando todas as localidades.',
          ),
        ),
      );
      _publish();
      unawaited(_refresh(newFilter: true));
    } else {
      setState(() {});
    }
  }

  void _publish() => widget.onCatalogChanged?.call(
    _loadError == null ? _experiences : null,
    _localityId,
  );

  Future<void> _chooseLocality() async {
    try {
      final selection = await showLocalityPicker(
        context,
        _localities!,
        allowAll: true,
      );
      if (selection == null || !mounted) return;
      final id = selection.locality?.id;
      await _localities!.select(_owner, id);
      if (!mounted) return;
      setState(() {
        _localityId = id;
        _generation++;
        _canLoadMore = false;
        _stale = true;
      });
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _publish();
      unawaited(_refresh(newFilter: true));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível selecionar a localidade. Tente novamente.',
            ),
          ),
        );
      }
    }
  }

  void _filterChanged({String? query, ExperienceCategory? category}) {
    setState(() {
      if (query != null) _query = query;
      if (category != null) _activeCategory = category;
      _generation++;
      if (widget.onRefresh == null) _canLoadMore = false;
    });
    _searchTimer?.cancel();
    if (widget.onRefresh != null) return;
    _searchTimer = Timer(const Duration(milliseconds: 250), () {
      if (mounted) unawaited(_refresh(newFilter: true));
    });
  }

  PublicExperienceRepository? get _repository =>
      widget.repository ??
      OfflineSyncScope.maybeOf(context)?.repositories.publicExperiences;

  List<PublicExperience> get _filteredExperiences {
    final category = _activeCategory == ExperienceCategory.all
        ? null
        : _activeCategory.name;
    final query = _query.trim().toLowerCase();
    return _experiences
        .where((experience) {
          final matchesCategory =
              category == null || experience.category == category;
          final matchesQuery =
              query.isEmpty ||
              '${experience.title} ${experience.providerName} ${experience.description ?? ''} ${experience.community ?? ''}'
                  .toLowerCase()
                  .contains(query);
          return experience.matchesLocality(_localityId) &&
              matchesCategory &&
              matchesQuery;
        })
        .toList(growable: false);
  }

  Future<void> _loadCachedExperiences() async {
    final generation = _generation;
    final repository = _repository;
    if (repository == null) {
      if (mounted) {
        setState(() => _loading = false);
        widget.onCatalogChanged?.call(null, _localityId);
      }
      return;
    }
    try {
      final experiences = await repository.list();
      if (!mounted) return;
      final scope = OfflineSyncScope.maybeOf(context);
      final profile = await scope?.repositories.profiles.readActive();
      final nextCursor = await scope?.repositories.metadata.cursor(
        profile?.id ?? 'public',
        SyncPuller.publicScope(
          localityId: _localityId,
          category: _activeCategory == ExperienceCategory.all
              ? null
              : _activeCategory.name,
          query: _query.isEmpty ? null : _query,
        ),
      );
      if (mounted && generation == _generation) {
        setState(() {
          _experiences = experiences;
          _loading = false;
          _loadError = null;
          _canLoadMore = widget.onRefresh != null
              ? experiences.isNotEmpty
              : nextCursor != null;
        });
        _publish();
      }
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _loadError = error;
          _loading = false;
        });
        _publish();
      }
    }
  }

  Future<void> _refresh({bool loadMore = false, bool newFilter = false}) async {
    if (_refreshing && !newFilter) {
      return;
    }
    final explicitRefresh = widget.onRefresh;
    final coordinator = OfflineSyncScope.maybeOf(context)?.coordinator;
    if (explicitRefresh == null && coordinator == null) {
      return;
    }
    setState(() => _refreshing = true);
    final generation = _generation;
    final localityId = _localityId;
    var refreshed = true;
    try {
      if (explicitRefresh != null) {
        await explicitRefresh();
      } else {
        final result = await coordinator!.refreshPublic(
          loadMore: loadMore,
          localityId: localityId,
          category: _activeCategory == ExperienceCategory.all
              ? null
              : _activeCategory.name,
          query: _query.isEmpty ? null : _query,
        );
        if (mounted && generation == _generation) {
          setState(() => _canLoadMore = result.nextCursor != null);
        }
      }
      if (!mounted || generation != _generation) return;
      await _loadCachedExperiences();
      if (mounted && refreshed && generation == _generation) {
        setState(() => _stale = false);
      }
    } catch (_) {
      refreshed = false;
      if (mounted && generation == _generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sem conexão. O conteúdo salvo continua disponível.'),
          ),
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _refreshing = false);
      }
    }
  }

  void _selectNavigation(TouristNavigationItem item) {
    if (item != TouristNavigationItem.explore) {
      showFeatureUnavailable(context, item.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final experiences = _filteredExperiences;
    return Scaffold(
      backgroundColor: AppVisualIdentity.pageBackground,
      appBar: widget.readOnly
          ? AppBar(title: const Text('Catálogo salvo'))
          : null,
      bottomNavigationBar: widget.readOnly || !widget.showNavigation
          ? null
          : TouristBottomNavigation(onItemSelected: _selectNavigation),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ExploreHeader(
              isRefreshing: _refreshing,
              stale: _stale,
              locationLabel:
                  _localities?.find(_localityId)?.displayName ??
                  'Todas as localidades',
              onSelectLocality: _chooseLocality,
              onChanged: (value) => _filterChanged(query: value),
              onRefresh: _refresh,
            ),
            SizedBox(
              height: 62,
              child: ListView.separated(
                key: const Key('explore-category-list'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: ExperienceCategory.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = ExperienceCategory.values[index];
                  final selected = category == _activeCategory;
                  return ChoiceChip(
                    key: Key('category-${category.name}'),
                    label: Text(category.label),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => _filterChanged(category: category),
                    selectedColor: AppVisualIdentity.primaryGreen,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected
                          ? AppVisualIdentity.primaryGreen
                          : AppVisualIdentity.subtleBorder,
                    ),
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppVisualIdentity.darkGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  );
                },
              ),
            ),
            Expanded(
              child: ResponsiveContent(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _loadError != null
                    ? Center(
                        child: TextButton(
                          onPressed: _initialize,
                          child: const Text(
                            'Não foi possível carregar. Tentar novamente',
                          ),
                        ),
                      )
                    : experiences.isEmpty
                    ? const _EmptyExperienceState()
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.separated(
                          key: const PageStorageKey('tourist-public-list'),
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount:
                              experiences.length + (_canLoadMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            if (index == experiences.length) {
                              return OutlinedButton.icon(
                                key: const Key('explore-load-more'),
                                onPressed: _refreshing
                                    ? null
                                    : () => _refresh(loadMore: true),
                                icon: const Icon(Icons.expand_more_rounded),
                                label: const Text('Carregar mais experiências'),
                              );
                            }
                            return _ExperienceCard(
                              experience: experiences[index],
                              onTap: () => Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ExperienceDetailPage(
                                    publicId: experiences[index].id,
                                    initialExperience: experiences[index],
                                    repository: _repository,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreHeader extends StatefulWidget {
  const _ExploreHeader({
    required this.isRefreshing,
    required this.stale,
    required this.onChanged,
    required this.onRefresh,
    required this.locationLabel,
    required this.onSelectLocality,
  });

  final bool isRefreshing;
  final bool stale;
  final ValueChanged<String> onChanged;
  final Future<void> Function() onRefresh;
  final String locationLabel;
  final VoidCallback onSelectLocality;

  @override
  State<_ExploreHeader> createState() => _ExploreHeaderState();
}

class _ExploreHeaderState extends State<_ExploreHeader> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 15),
    child: ResponsiveContent(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 18,
                color: AppVisualIdentity.primaryGreen,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  key: const Key('explore-select-locality'),
                  onTap: widget.onSelectLocality,
                  child: Text(
                    widget.locationLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppVisualIdentity.darkGreen,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  widget.stale ? 'Conteúdo salvo offline' : 'Atualizado',
                  key: const Key('explore-cache-status'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: AppVisualIdentity.mutedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const Key('explore-refresh'),
                tooltip: 'Atualizar experiências',
                onPressed: widget.isRefreshing ? null : widget.onRefresh,
                icon: widget.isRefreshing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('explore-search'),
            controller: _controller,
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              hintText: 'Buscar experiências...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: AppVisualIdentity.fieldBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.experience, required this.onTap});

  final PublicExperience experience;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    key: Key('experience-${experience.id}'),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppVisualIdentity.subtleBorder),
    ),
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PublicExperienceImage(experience: experience),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  experience.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppVisualIdentity.darkGreen,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  experience.providerName,
                  style: const TextStyle(color: AppVisualIdentity.mutedText),
                ),
                if (experience.community != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    experience.community!,
                    style: const TextStyle(color: AppVisualIdentity.mutedText),
                  ),
                ],
                if (experience.description != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    experience.description!,
                    style: const TextStyle(color: AppVisualIdentity.mutedText),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  publicExperiencePrice(experience),
                  style: const TextStyle(
                    color: AppVisualIdentity.primaryGreen,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (experience.availability != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    experience.availability!,
                    style: const TextStyle(
                      color: AppVisualIdentity.mutedText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyExperienceState extends StatelessWidget {
  const _EmptyExperienceState();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Text(
        'Nenhuma experiência pública está disponível no cache.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppVisualIdentity.mutedText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}
