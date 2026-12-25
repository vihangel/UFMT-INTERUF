import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/services/local_storage_service.dart';
import 'package:interufmt/core/services/pending_vote_store.dart';
import 'package:interufmt/core/services/voting_service.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:interufmt/features/users/login/auth/auth_viewmodel.dart';
import 'package:provider/provider.dart';

/// Reage ao link que chega por e-mail, esteja o app em que tela estiver:
/// avisa que o login deu certo (ou que o link não vale mais) e registra o voto
/// escolhido antes do login.
class SessionListener extends StatefulWidget {
  final GoRouter router;
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  const SessionListener({
    super.key,
    required this.router,
    required this.messengerKey,
    required this.child,
  });

  @override
  State<SessionListener> createState() => _SessionListenerState();
}

class _SessionListenerState extends State<SessionListener> {
  late final AuthViewModel _auth = context.read<AuthViewModel>();
  late final VotingService _voting = context.read<VotingService>();
  final _pendingVote = PendingVoteStore();

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
    // O link pode ter sido processado antes de a primeira tela aparecer.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onAuthChanged());
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final linkError = _auth.takeLinkError();
    if (linkError != null) _show(linkError);
    if (_auth.takeSignedInByLink()) unawaited(_afterLogin());
  }

  Future<void> _afterLogin() async {
    final vote = await _pendingVote.read();
    if (vote == null) {
      _show('Login realizado com sucesso!');
      _goHomeFrom(const {'/login'});
      return;
    }
    await _registerVote(vote);
  }

  Future<void> _registerVote(PendingVote vote) async {
    try {
      await _voting.vote(vote.athleticId);
      await LocalStorageService().saveChosenAthletic(
        id: vote.athleticId,
        name: vote.nickname,
        series: vote.series,
      );
      await _pendingVote.clear();
      _show('Login feito e voto registrado para ${vote.nickname}!');
      _goHomeFrom(const {'/', '/login'});
    } catch (error) {
      _show(
        'Você entrou, mas o voto não foi registrado. '
        '${friendlyErrorMessage(error, action: 'registrar o voto')}',
        action: SnackBarAction(
          label: 'Tentar de novo',
          onPressed: () => _registerVote(vote),
        ),
      );
    }
  }

  void _goHomeFrom(Set<String> pages) {
    if (!mounted) return;
    final matches = widget.router.routerDelegate.currentConfiguration;
    if (matches.isNotEmpty && pages.contains(matches.last.matchedLocation)) {
      // Fecha avisos abertos ("Verifique seu e-mail") junto com a tela.
      widget.router.go('/home');
    }
  }

  void _show(String text, {SnackBarAction? action}) {
    widget.messengerKey.currentState
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          duration: const Duration(seconds: 6),
          persist: false,
          action: action,
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
