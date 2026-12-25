import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Volta para a tela anterior ou, se a tela foi aberta direto por um link,
/// para o início.
class HomeBackButton extends StatelessWidget {
  const HomeBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BackButton(
      onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
    );
  }
}
