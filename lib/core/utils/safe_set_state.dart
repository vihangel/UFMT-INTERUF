import 'package:flutter/widgets.dart';

/// Ignora `setState` quando a tela já foi fechada, o que acontece se o usuário
/// sai antes de uma requisição terminar.
mixin SafeSetState<T extends StatefulWidget> on State<T> {
  @override
  void setState(VoidCallback fn) {
    if (mounted) super.setState(fn);
  }
}
