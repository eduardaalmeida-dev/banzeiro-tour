import 'package:flutter/material.dart';

import '../../../domain/offline_sync/offline_models.dart';
import '../../../domain/provider_catalog/models.dart';
import '../state/provider_catalog_controller.dart';

class ProviderProfileIdentity {
  const ProviderProfileIdentity({
    required this.name,
    required this.description,
    required this.verificationLabel,
    required this.verificationColor,
  });

  final String name;
  final String description;
  final String verificationLabel;
  final Color verificationColor;

  factory ProviderProfileIdentity.resolve(
    ProviderCatalogController controller, {
    AuthenticatedProfile? profile,
  }) {
    final resolved = profile ?? controller.profile;
    if (resolved == null) {
      return const ProviderProfileIdentity(
        name: 'Perfil de prestador',
        description: 'Informações do perfil indisponíveis offline.',
        verificationLabel: 'Perfil ainda não sincronizado',
        verificationColor: Color(0xFF6B8275),
      );
    }
    return ProviderProfileIdentity(
      name: resolved.name,
      description: resolved.serviceDescription?.trim().isNotEmpty == true
          ? resolved.serviceDescription!
          : 'Descrição do serviço ainda não informada.',
      verificationLabel: resolved.verified
          ? 'Conta verificada'
          : 'Homologação pendente',
      verificationColor: resolved.verified
          ? const Color(0xFFD7F1D9)
          : const Color(0xFFFFE8B3),
    );
  }
}

class CatalogSyncBadge extends StatelessWidget {
  const CatalogSyncBadge({super.key, required this.metadata});

  final CatalogSyncMetadata metadata;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (metadata.status) {
      CatalogSyncStatus.pending => (
        'Publicação pendente',
        const Color(0xFFE6F2FF),
      ),
      CatalogSyncStatus.syncing => ('Sincronizando', const Color(0xFFE6F2FF)),
      CatalogSyncStatus.synced => ('Sincronizado', const Color(0xFFD7F1D9)),
      CatalogSyncStatus.failed => (
        'Falha ao sincronizar',
        const Color(0xFFFFE1E1),
      ),
      CatalogSyncStatus.conflict => (
        'Conflito de versão',
        const Color(0xFFFFE1E1),
      ),
      CatalogSyncStatus.draft => ('Rascunho local', const Color(0xFFFFE8B3)),
      CatalogSyncStatus.legacy => ('Registro legado', const Color(0xFFECECEC)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF315548),
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
