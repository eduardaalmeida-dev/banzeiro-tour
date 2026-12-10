import 'package:flutter/material.dart';

import '../../../core/services/auth_session.dart';
import '../../../core/theme/app_visual_identity.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../auth/logout_button.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';

class TouristProfilePage extends StatelessWidget {
  const TouristProfilePage({
    super.key,
    required this.profile,
    this.identityLoading = false,
    this.onRetryIdentity,
    this.experienceCount,
    this.experiencesLoading = false,
    this.onRetryExperiences,
    this.session,
  });
  final AuthenticatedProfile? profile;
  final bool identityLoading;
  final VoidCallback? onRetryIdentity;
  final int? experienceCount;
  final bool experiencesLoading;
  final VoidCallback? onRetryExperiences;
  final AuthSession? session;

  Widget _buildStatistics(BuildContext context) {
    final cards = <Widget>[
      const _ProfileStat(
        icon: Icons.confirmation_num_outlined,
        value: '—',
        label: 'Vouchers',
        detail: 'Em breve',
      ),
      const _ProfileStat(
        icon: Icons.star_border_rounded,
        value: '—',
        label: 'Selos',
        detail: 'Em breve',
        color: Color(0xFFFFB300),
      ),
      _ProfileStat(
        icon: Icons.menu_book_outlined,
        value: experiencesLoading ? '…' : experienceCount?.toString() ?? '—',
        label: 'Experiências disponíveis',
        detail: 'No catálogo salvo',
        statKey: const Key('profile-experience-count'),
      ),
    ];
    if (MediaQuery.textScalerOf(context).scale(12) > 16) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            cards[i],
          ],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: cards[i]),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppVisualIdentity.pageBackground,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          const DashboardAppBar(title: 'Perfil'),
          Expanded(
            child: SingleChildScrollView(
              child: ResponsiveContent(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          side: const BorderSide(
                            color: AppVisualIdentity.subtleBorder,
                          ),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const CircleAvatar(
                                radius: 36,
                                backgroundColor: AppVisualIdentity.darkGreen,
                                child: Icon(
                                  Icons.waves_rounded,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (identityLoading)
                                const CircularProgressIndicator()
                              else if (profile == null)
                                TextButton(
                                  onPressed: onRetryIdentity,
                                  child: const Text(
                                    'Não foi possível carregar seu perfil. Tentar novamente',
                                  ),
                                )
                              else
                                Text(
                                  profile!.name,
                                  key: const Key('tourist-profile-name'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppVisualIdentity.darkGreen,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildStatistics(context),
                      if (!experiencesLoading && experienceCount == null)
                        TextButton(
                          onPressed: onRetryExperiences,
                          child: const Text(
                            'Resumo indisponível. Tentar novamente',
                          ),
                        ),
                      const SizedBox(height: 20),
                      Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          side: const BorderSide(
                            color: AppVisualIdentity.subtleBorder,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(
                                Icons.menu_book_outlined,
                                color: AppVisualIdentity.primaryGreen,
                              ),
                              title: const Text('Meu Passaporte Verde'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => showFeatureUnavailable(
                                context,
                                'Passaporte Verde',
                              ),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(
                                Icons.confirmation_num_outlined,
                                color: AppVisualIdentity.primaryGreen,
                              ),
                              title: const Text('Meus Vouchers'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () =>
                                  showFeatureUnavailable(context, 'Vouchers'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      LogoutButton(session: session),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.detail,
    this.color = AppVisualIdentity.primaryGreen,
    this.statKey,
  });
  final IconData icon;
  final String value;
  final String label;
  final String detail;
  final Color color;
  final Key? statKey;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: EdgeInsets.zero,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: AppVisualIdentity.subtleBorder),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            key: statKey,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: AppVisualIdentity.darkGreen,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppVisualIdentity.mutedText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: AppVisualIdentity.mutedText,
            ),
          ),
        ],
      ),
    ),
  );
}
