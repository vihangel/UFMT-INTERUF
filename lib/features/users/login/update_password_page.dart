import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/theme/app_styles.dart';
import 'package:interufmt/core/utils/validators.dart';
import 'package:interufmt/core/widgets/app_buttons.dart';
import 'package:interufmt/core/widgets/app_form_field.dart';
import 'package:interufmt/features/users/login/auth/auth_viewmodel.dart';
import 'package:provider/provider.dart';

/// Aberta pelo link de recuperação que chega por e-mail.
class UpdatePasswordPage extends StatefulWidget {
  static const routename = 'update-password';
  const UpdatePasswordPage({super.key});

  @override
  State<UpdatePasswordPage> createState() => _UpdatePasswordPageState();
}

class _UpdatePasswordPageState extends State<UpdatePasswordPage> {
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final error = await context.read<AuthViewModel>().updatePassword(
      _passwordController.text,
    );
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Senha atualizada com sucesso!')),
    );
    if (error == null) router.go('/home');
  }

  void _skip() {
    final router = GoRouter.of(context);
    context.read<AuthViewModel>().cancelPasswordRecovery();
    router.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthViewModel>().isLoading;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova senha'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Crie a senha que você vai usar para entrar.',
                      style: AppStyles.body,
                    ),
                    const SizedBox(height: 24),
                    AppFormField(
                      controller: _passwordController,
                      label: 'Nova senha',
                      isPassword: true,
                      validator: validateNewPassword,
                    ),
                    const SizedBox(height: 16),
                    AppFormField(
                      controller: _confirmationController,
                      label: 'Repita a nova senha',
                      isPassword: true,
                      validator: (value) => value == _passwordController.text
                          ? null
                          : 'As senhas não coincidem',
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      onPressed: _save,
                      label: 'Atualizar senha',
                      loading: loading,
                      expand: true,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: loading ? null : _skip,
                      child: const Text('Agora não'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
