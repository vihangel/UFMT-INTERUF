import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/data/services/local_storage_service.dart';
import 'package:interufmt/core/theme/app_colors.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:interufmt/core/widgets/home_back_button.dart';
import 'package:interufmt/features/escolha_atletica_page.dart';
import 'package:interufmt/features/users/login/login_page.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:url_launcher/url_launcher.dart';

/// Conta de quem usa o app: sair, excluir a conta e ler a política.
class AccountPage extends StatefulWidget {
  static const String routename = 'account';
  static final Uri privacyPolicy = Uri.parse(
    'https://www.vihangel.com.br/projetos/interufmt/politica-de-privacidade',
  );

  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  static const _danger = Color(0xFFB3261E);

  late final AuthService _auth = context.read<AuthService>();
  StreamSubscription<void>? _authChanges;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _authChanges = _auth.onAuthStateChange.listen((_) {
      if (mounted) setState(() {});
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openPrivacyPolicy() async {
    var opened = false;
    try {
      opened = await launchUrl(
        AccountPage.privacyPolicy,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Tratado abaixo, como quando não há navegador.
    }
    if (!opened && mounted) {
      _showMessage('Não foi possível abrir a política de privacidade.');
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await _auth.signOut();
      if (mounted) _showMessage('Você saiu da conta.');
    } catch (error) {
      if (mounted) {
        _showMessage(friendlyErrorMessage(error, action: 'sair da conta'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDeletion() async {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(
        email: _auth.userEmail ?? '',
        onDelete: _deleteAccount,
      ),
    );
    if (deleted != true || !mounted) return;

    _showMessage('Sua conta foi excluída.');
    context.goNamed(EscolhaAtleticaPage.routename);
  }

  Future<void> _deleteAccount() async {
    await _auth.deleteAccount();
    try {
      await LocalStorageService().clearAccountData();
    } catch (error) {
      // A conta já foi excluída; uma falha aqui não pode parecer o contrário.
      debugPrint('Falha ao limpar os dados do aparelho: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = _auth.isAuthenticated;
    return Scaffold(
      appBar: AppBar(
        leading: const HomeBackButton(),
        title: const Text('Minha conta'),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (loggedIn) ..._account() else _SignInCard(auth: _auth),
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    onTap: _openPrivacyPolicy,
                    leading: const Icon(
                      Icons.privacy_tip_outlined,
                      color: AppColors.primary,
                    ),
                    title: const Text('Política de privacidade'),
                    trailing: const Icon(
                      Icons.open_in_new,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                if (loggedIn) ...[const SizedBox(height: 32), _deletion()],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _account() => [
    Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.account_circle, color: AppColors.primary),
        title: const Text(
          'Conectado como',
          style: TextStyle(fontSize: 14, color: AppColors.secondaryText),
        ),
        subtitle: Text(
          _auth.userEmail ?? 'E-mail não informado',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryText,
          ),
        ),
      ),
    ),
    const SizedBox(height: 16),
    OutlinedButton.icon(
      onPressed: _busy ? null : _signOut,
      icon: const Icon(Icons.logout),
      label: const Text('Sair da conta'),
    ),
  ];

  Widget _deletion() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Excluir a conta apaga seu cadastro e seu voto. Não dá para desfazer.',
        style: TextStyle(height: 1.4, color: AppColors.secondaryText),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _busy ? null : _confirmDeletion,
        style: OutlinedButton.styleFrom(
          foregroundColor: _danger,
          side: const BorderSide(color: _danger),
        ),
        icon: const Icon(Icons.delete_outline),
        label: const Text('Excluir conta'),
      ),
    ],
  );
}

/// Fica aberto durante a exclusão, para o erro aparecer onde a pessoa está.
class _DeleteAccountDialog extends StatefulWidget {
  final String email;
  final Future<void> Function() onDelete;

  const _DeleteAccountDialog({required this.email, required this.onDelete});

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await widget.onDelete();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = friendlyErrorMessage(error, action: 'excluir a conta');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Excluir sua conta?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A conta ${widget.email}, seu perfil e seu voto no torcidômetro '
              'serão apagados agora. Não dá para desfazer.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: _AccountPageState._danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: _AccountPageState._danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: _deleting ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _AccountPageState._danger,
              minimumSize: const Size(64, 48),
            ),
            onPressed: _deleting ? null : _delete,
            child: _deleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Excluindo a conta',
                    ),
                  )
                : const Text('Excluir conta'),
          ),
        ],
      ),
    );
  }
}

/// A maioria entra por link no e-mail e não tem senha, então esse é o caminho
/// principal; a senha fica como alternativa.
class _SignInCard extends StatefulWidget {
  final AuthService auth;

  const _SignInCard({required this.auth});

  @override
  State<_SignInCard> createState() => _SignInCardState();
}

class _SignInCardState extends State<_SignInCard> {
  final _email = TextEditingController();
  bool _sending = false;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    final email = _email.text.trim();
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
      _sentTo = null;
    });
    String? error;
    try {
      await widget.auth.signInWithMagicLink(email);
    } catch (e) {
      error = e is AuthException && !isConnectionError(e)
          ? e.message
          : friendlyErrorMessage(e, action: 'enviar o link');
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
      _sentTo = error == null ? email : null;
    });
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Entre na sua conta',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'A conta serve para votar no torcidômetro. Depois de entrar, você '
            'também pode excluí-la aqui.',
            style: TextStyle(height: 1.4, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _email,
            enabled: !_sending,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            onSubmitted: (_) => _sendLink(),
            decoration: InputDecoration(
              labelText: 'E-mail',
              hintText: 'nome@sou.ufmt.br',
              errorText: _error,
              errorMaxLines: 4,
              border: const OutlineInputBorder(),
            ),
          ),
          if (_sentTo != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                'Link enviado para $_sentTo. Abra o e-mail neste aparelho.',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGreen,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _sending ? null : _sendLink,
            child: Text(_sending ? 'Enviando...' : 'Receber link por e-mail'),
          ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => context.pushNamed(LoginPage.routename),
            child: const Text('Entrar com senha'),
          ),
        ],
      ),
    ),
  );
}
