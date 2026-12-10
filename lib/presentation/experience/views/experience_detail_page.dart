import 'package:flutter/material.dart';

import '../../../core/theme/app_visual_identity.dart';
import '../../../data/repositories/offline_sync_repositories.dart';
import '../../../data/repositories/catalog_image_repositories.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../offline_sync_scope.dart';
import '../widgets/public_experience_image.dart';

typedef ExperienceScheduleAction = Future<void> Function(
  BuildContext context,
  PublicExperience experience,
);

String publicExperiencePrice(PublicExperience experience) {
  final price = experience.price;
  if (price == null || !price.isFinite) return 'Preço não informado';
  final value = price.toStringAsFixed(2).replaceAll('.', ',');
  return 'R\$ $value${experience.priceUnit == null ? '' : ' ${experience.priceUnit}'}';
}

String publicExperienceCategory(String category) => switch (category) {
  'boats' => 'Barcos Fluviais',
  'trails' => 'Trilhas na Selva',
  'crafts' => 'Artesanato',
  'food' => 'Culinária',
  _ => 'Experiência',
};

class ExperienceDetailPage extends StatefulWidget {
  const ExperienceDetailPage({
    super.key,
    required this.publicId,
    this.initialExperience,
    this.repository,
    this.images,
    this.onSchedule,
  });
  final String publicId;
  final PublicExperience? initialExperience;
  final PublicExperienceRepository? repository;
  final PublicExperienceImageRepository? images;
  final ExperienceScheduleAction? onSchedule;
  @override
  State<ExperienceDetailPage> createState() => _ExperienceDetailPageState();
}

class _ExperienceDetailPageState extends State<ExperienceDetailPage> {
  Future<PublicExperience?>? _item;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_item != null) return;
    final repository =
        widget.repository ??
        OfflineSyncScope.maybeOf(context)?.repositories.publicExperiences;
    _item = widget.initialExperience?.id == widget.publicId
        ? Future.value(widget.initialExperience)
        : repository?.findById(widget.publicId) ?? Future.value(null);
  }

  Future<void> _schedule(PublicExperience experience) async {
    if (widget.onSchedule != null) {
      await widget.onSchedule!(context, experience);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Agendamento ainda não disponível. Nenhuma reserva foi criada.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PublicExperience?>(
    future: _item,
    builder: (context, snapshot) {
      final experience = snapshot.data;
      return Scaffold(
        backgroundColor: AppVisualIdentity.pageBackground,
        appBar: AppBar(title: const Text('Detalhes da oferta')),
        bottomNavigationBar: experience == null
            ? null
            : _ScheduleBar(
                experience: experience,
                onPressed: () => _schedule(experience),
              ),
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(child: CircularProgressIndicator())
            : experience == null
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Oferta não disponível no conteúdo salvo'),
                ),
              )
            : SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                      key: const Key('experience-detail-scroll'),
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        PublicExperienceImage(
                          experience: experience,
                          repository: widget.images,
                          height: 240,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                publicExperienceCategory(experience.category),
                                style: const TextStyle(
                                  color: AppVisualIdentity.primaryGreen,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                experience.title,
                                key: const Key('detail-title'),
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                experience.community ??
                                    'Comunidade/localidade não informada',
                              ),
                              const SizedBox(height: 12),
                              Text(
                                publicExperiencePrice(experience),
                                style: const TextStyle(
                                  fontSize: 21,
                                  color: AppVisualIdentity.primaryGreen,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 20),
                              _CategoryDetails(experience: experience),
                              const SizedBox(height: 20),
                              Text(
                                'Sobre a experiência',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                experience.description ??
                                    'Descrição não informada',
                                key: const Key('detail-description'),
                                style: const TextStyle(height: 1.6),
                              ),
                              const SizedBox(height: 24),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.person_outline,
                                        size: 36,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              experience.providerName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              switch (experience.providerRole) {
                                                'barqueiro' => 'Barqueiro',
                                                'guia' => 'Guia',
                                                'artesa' => 'Artesã',
                                                'cozinheira' => 'Cozinheira',
                                                _ => 'Prestador local',
                                              },
                                            ),
                                            if (experience.providerVerified)
                                              const Text(
                                                'Prestador verificado',
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _cacheLabel(experience.cachedAt),
                                style: const TextStyle(
                                  color: AppVisualIdentity.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Conteúdo salvo: capacidade, estoque e porções podem estar desatualizados. A consulta não confirma disponibilidade.',
                                style: TextStyle(
                                  color: AppVisualIdentity.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      );
    },
  );

  String _cacheLabel(DateTime? date) {
    if (date == null) return 'Data de sincronização não disponível';
    final local = date.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'Última sincronização: ${two(local.day)}/${two(local.month)}/${local.year} ${two(local.hour)}:${two(local.minute)}';
  }
}

class _CategoryDetails extends StatelessWidget {
  const _CategoryDetails({required this.experience});
  final PublicExperience experience;
  @override
  Widget build(BuildContext context) {
    final labels = switch (experience.category) {
      'boats' => {
        'boat_name': 'Embarcação',
        'origin': 'Origem',
        'destination': 'Destino',
        'departure_time': 'Partida',
        'max_capacity': 'Capacidade',
      },
      'trails' => {
        'duration': 'Duração',
        'level': 'Dificuldade',
        'max_people': 'Limite de pessoas',
      },
      'crafts' => {
        'raw_material': 'Matéria-prima',
        'quantity': 'Estoque informado',
      },
      'food' => {
        'meal_type': 'Tipo de refeição',
        'dish_name': 'Prato',
        'time_window': 'Atendimento',
        'max_portions': 'Limite de porções',
      },
      _ => <String, String>{},
    };
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final entry in labels.entries)
          if (experience.details[entry.key] != null &&
              '${experience.details[entry.key]}'.trim().isNotEmpty)
            Container(
              constraints: const BoxConstraints(minWidth: 120),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppVisualIdentity.subtleBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.value,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppVisualIdentity.mutedText,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${experience.details[entry.key]}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _ScheduleBar extends StatelessWidget {
  const _ScheduleBar({required this.experience, required this.onPressed});
  final PublicExperience experience;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final price = Text(
                publicExperiencePrice(experience),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              );
              final button = FilledButton.icon(
                key: const Key('detail-schedule'),
                onPressed: onPressed,
                icon: const Icon(Icons.waves),
                label: const Text(
                  'Agendar Experiência Direta',
                  textAlign: TextAlign.center,
                ),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              );
              if (constraints.maxWidth < 500 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [price, const SizedBox(height: 10), button],
                );
              }
              return Row(
                children: [
                  Expanded(child: price),
                  const SizedBox(width: 16),
                  button,
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
