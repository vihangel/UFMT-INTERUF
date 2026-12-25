import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/data/services/profile_service.dart';
import 'package:interufmt/features/admin/auth/admin_login_page.dart';
import 'package:interufmt/features/users/login/login_viewmodel.dart';
import 'package:interufmt/features/users/login/widgets/register_button.dart';
import 'package:provider/provider.dart';

import 'widgets/login_form.dart';

class LoginPage extends StatelessWidget {
  static const String routename = 'login';
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LoginViewModel(
        context.read<AuthService>(),
        context.read<ProfileService>(),
      ),
      child: Consumer<LoginViewModel>(
        builder: (context, vm, child) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (vm.error != null) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(vm.error!)));
            }
          });
          return child!;
        },
        child: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Consumer<LoginViewModel>(
                      builder: (context, _, _) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Logo + título
                            Column(
                              children: [
                                const SizedBox(height: 24),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.asset(
                                    'assets/app/icon.png',
                                    width: 88,
                                    height: 88,
                                    semanticLabel: 'InterUFMT',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Card do formulário
                            Card(
                              elevation: 1,
                              clipBehavior: Clip.antiAlias,
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    const LoginForm(),
                                    const SizedBox(height: 20),
                                    const RegisterButton(),
                                    TextButton(
                                      onPressed: () {
                                        context.goNamed(
                                          AdminLoginPage.routename,
                                        );
                                      },
                                      child: const Text('Sou administrador'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
