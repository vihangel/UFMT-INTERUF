import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/theme/app_styles.dart';
import 'package:interufmt/core/utils/validators.dart';
import 'package:interufmt/core/widgets/app_buttons.dart';
import 'package:interufmt/core/widgets/app_form_field.dart';
import 'package:interufmt/features/admin/admin_panel_page.dart';
import 'package:interufmt/features/admin/auth/admin_login_viewmodel.dart';
import 'package:interufmt/features/users/login/login_page.dart';
import 'package:provider/provider.dart';

class AdminLoginPage extends StatefulWidget {
  static const String routename = '/admin-login';
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  late final AdminLoginViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = AdminLoginViewModel(context.read<AuthService>());
    _skipIfAllowed();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _skipIfAllowed() async {
    if (await _viewModel.hasAccess() && mounted) _openPanel();
  }

  void _openPanel() => context.goNamed(AdminPanelPage.routename);

  Future<void> _login() async {
    if (!(_viewModel.formKey.currentState?.validate() ?? false)) return;
    final error = await _viewModel.login();
    if (!mounted) return;
    if (error == null) {
      _openPanel();
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Consumer<AdminLoginViewModel>(
                builder: (context, viewModel, child) {
                  return Form(
                    key: viewModel.formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Login do Administrador', style: AppStyles.title),
                        Text(
                          'Acesso restrito ao painel de controle.',
                          style: AppStyles.body,
                        ),
                        const SizedBox(height: 32),
                        AppFormField(
                          controller: viewModel.emailController,
                          label: 'E-mail',
                          hintText: 'admin@email.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: validateEmail,
                        ),
                        const SizedBox(height: 16),
                        AppFormField(
                          controller: viewModel.passwordController,
                          label: 'Senha',
                          hintText: 'Digite sua senha',
                          isPassword: true,
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Informe a senha'
                              : null,
                        ),
                        const SizedBox(height: 24),
                        AppButton(
                          label: 'Entrar',
                          loading: viewModel.loading,
                          expand: true,
                          onPressed: _login,
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () => context.goNamed(LoginPage.routename),
                          child: const Text('Voltar ao login de usuário'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
