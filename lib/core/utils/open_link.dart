import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre um endereço fora do app e avisa quando não dá certo.
///
/// Não usa `canLaunchUrl`: no Android 11+ ele devolve false para links https
/// quando o manifesto não declara `<queries>`, e o link nunca abria.
Future<void> openLink(
  BuildContext context,
  String url, {
  String failureMessage = 'Não foi possível abrir o link.',
}) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url.trim()),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    // Tratado abaixo, como quando não há aplicativo para o endereço.
  }
  if (!opened && messenger.mounted) {
    messenger.showSnackBar(SnackBar(content: Text(failureMessage)));
  }
}
