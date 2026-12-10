import 'package:flutter/material.dart';

import '../../core/services/auth_session.dart';
import '../../core/theme/app_visual_identity.dart';
import '../provider/state/provider_catalog_controller.dart';
import 'session_transition.dart';
import 'views/login_view.dart';

class LogoutButton extends StatefulWidget {
  const LogoutButton({super.key, this.session, this.controller});
  final AuthSession? session;
  final ProviderCatalogController? controller;
  @override
  State<LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends State<LogoutButton> {
  bool _busy = false;
  Future<void> _logout() async {
    if (_busy) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await endAuthenticatedSession(
        context,
        session: widget.session,
        providerController: widget.controller,
      );
      if (navigator.mounted) {
        navigator.pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const LoginView()),
          (_) => false,
        );
      }
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível encerrar a sessão. Tente novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      key: const Key('logout-button'),
      onPressed: _busy ? null : _logout,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppVisualIdentity.darkGreen,
        side: const BorderSide(color: AppVisualIdentity.darkGreen),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: Theme.of(context).textTheme.labelLarge
            ?.copyWith(fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.logout_rounded, size: 20),
      label: Text(_busy ? 'Saindo…' : 'Sair da Conta'),
    ),
  );
}
