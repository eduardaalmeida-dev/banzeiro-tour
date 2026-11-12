import 'package:flutter/material.dart';

import '../../../core/theme/app_visual_identity.dart';
import '../../../data/repositories/offline_sync_repositories.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../dashboard/models/dashboard_models.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';
import '../../offline_sync_scope.dart';

class TouristExplorePage extends StatefulWidget {
  const TouristExplorePage({super.key, this.repository, this.onRefresh});

  final PublicExperienceRepository? repository;
  final Future<void> Function()? onRefresh;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) {
      _loadCachedExperiences();
    }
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
              '${experience.title} ${experience.providerName} ${experience.description ?? ''}'
                  .toLowerCase()
                  .contains(query);
          return matchesCategory && matchesQuery;
        })
        .toList(growable: false);
  }

  Future<void> _loadCachedExperiences() async {
    final repository = _repository;
    if (repository == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }
    final experiences = await repository.list();
    if (mounted) {
      setState(() {
        _experiences = experiences;
        _loading = false;
        _canLoadMore = experiences.isNotEmpty;
      });
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) {
      return;
    }
    final explicitRefresh = widget.onRefresh;
    final coordinator = OfflineSyncScope.maybeOf(context)?.coordinator;
    if (explicitRefresh == null && coordinator == null) {
      return;
    }
    setState(() => _refreshing = true);
    var refreshed = true;
    try {
      if (explicitRefresh != null) {
        await explicitRefresh();
      } else {
        final result = await coordinator!.retryNow();
        refreshed = result.succeeded;
        if (mounted) {
          setState(() => _canLoadMore = result.pulled?.nextCursor != null);
        }
      }
      await _loadCachedExperiences();
      if (mounted && refreshed) {
        setState(() => _stale = false);
      }
    } finally {
      if (mounted) {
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
      bottomNavigationBar: TouristBottomNavigation(
        onItemSelected: _selectNavigation,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ExploreHeader(
              isRefreshing: _refreshing,
              stale: _stale,
              onChanged: (value) => setState(() => _query = value),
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
                    onSelected: (_) =>
                        setState(() => _activeCategory = category),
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
                    : experiences.isEmpty
                    ? const _EmptyExperienceState()
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount:
                              experiences.length + (_canLoadMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            if (index == experiences.length) {
                              return OutlinedButton.icon(
                                key: const Key('explore-load-more'),
                                onPressed: _refreshing ? null : _refresh,
                                icon: const Icon(Icons.expand_more_rounded),
                                label: const Text('Carregar mais experiências'),
                              );
                            }
                            return _ExperienceCard(
                              experience: experiences[index],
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
  });

  final bool isRefreshing;
  final bool stale;
  final ValueChanged<String> onChanged;
  final Future<void> Function() onRefresh;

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
              const Expanded(
                child: Text(
                  'RDS Rio Negro, AM',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppVisualIdentity.darkGreen,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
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
  const _ExperienceCard({required this.experience});

  final PublicExperience experience;

  @override
  Widget build(BuildContext context) => Container(
    key: Key('experience-${experience.id}'),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppVisualIdentity.subtleBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardNetworkImage(
          imageUrl: experience.imageUrl ?? '',
          semanticLabel: 'Imagem de ${experience.title}',
          height: 176,
        ),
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
              if (experience.description != null) ...[
                const SizedBox(height: 8),
                Text(
                  experience.description!,
                  style: const TextStyle(color: AppVisualIdentity.mutedText),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                experience.price == null
                    ? experience.availability ?? 'Consulte disponibilidade'
                    : 'R\$ ${experience.price!.toStringAsFixed(experience.price! % 1 == 0 ? 0 : 2)}${experience.priceUnit == null ? '' : ' / ${experience.priceUnit}'}',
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
