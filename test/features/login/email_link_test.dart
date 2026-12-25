import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/repositories/auth_repository.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/routes/app_routes.dart';
import 'package:interufmt/core/services/pending_vote_store.dart';
import 'package:interufmt/core/services/voting_service.dart';
import 'package:interufmt/core/widgets/session_listener.dart';
import 'package:interufmt/features/users/login/auth/auth_viewmodel.dart';
import 'package:interufmt/features/users/login/update_password_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthService implements AuthService {
  final events = StreamController<AuthState>.broadcast();
  final passwords = <String>[];
  Object? passwordError;
  bool passwordLogin = false;

  @override
  Stream<AuthState> get onAuthStateChange => events.stream;
  @override
  User? get currentUser => null;
  @override
  bool get isAuthenticated => true;
  @override
  bool takePasswordLogin() {
    final value = passwordLogin;
    passwordLogin = false;
    return value;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (passwordError != null) throw passwordError!;
    passwords.add(newPassword);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeVotingService implements VotingService {
  final votes = <String>[];
  int failures = 0;

  @override
  Future<void> vote(String athleticId) async {
    if (failures-- > 0) throw Exception('SocketException');
    votes.add(athleticId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Usa as rotas reais, menos as telas que consultam o banco.
Future<GoRouter> pumpApp(
  WidgetTester tester,
  FakeAuthService auth,
  FakeVotingService voting, {
  String initial = '/baixar-app',
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  late GoRouter router;
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthService>.value(value: auth),
        Provider<VotingService>.value(value: voting),
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(AuthRepository(auth)),
        ),
      ],
      child: Builder(
        builder: (context) {
          final real = AppRoutes.getRouter(
            context,
            GlobalKey<NavigatorState>(),
            initial,
          );
          addTearDown(real.dispose);
          router = GoRouter(
            initialLocation: initial,
            refreshListenable: context.read<AuthViewModel>(),
            redirect: real.configuration.topRedirect,
            routes: [
              for (final path in ['/', '/home', '/login', '/baixar-app'])
                GoRoute(
                  path: path,
                  builder: (_, _) => Scaffold(body: Text('tela $path')),
                ),
              GoRoute(
                path: '/update-password',
                builder: (_, _) => const UpdatePasswordPage(),
              ),
            ],
          );
          return MaterialApp.router(
            scaffoldMessengerKey: messengerKey,
            routerConfig: router,
            builder: (_, child) => SessionListener(
              router: router,
              messengerKey: messengerKey,
              child: child!,
            ),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

const signedIn = AuthState(AuthChangeEvent.signedIn, null);
const recovery = AuthState(AuthChangeEvent.passwordRecovery, null);
const vote = (athleticId: 'a1', nickname: 'Trojan', series: 'Série A');

void main() {
  late FakeAuthService auth;
  late FakeVotingService voting;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthService();
    voting = FakeVotingService();
  });

  test('o endereço dos links é o que os aplicativos sabem abrir', () {
    expect(AuthService.emailRedirectUrl, 'interufmt://auth-callback');
  });

  group('recuperação de senha', () {
    Future<void> submit(WidgetTester tester, String a, String b) async {
      await tester.enterText(find.byType(TextFormField).first, a);
      await tester.enterText(find.byType(TextFormField).last, b);
      await tester.tap(find.text('Atualizar senha'));
      await tester.pumpAndSettle();
    }

    testWidgets('o link leva à tela de nova senha e depois ao início', (
      tester,
    ) async {
      final router = await pumpApp(tester, auth, voting);
      auth.events.add(recovery);
      await tester.pumpAndSettle();
      expect(find.byType(UpdatePasswordPage), findsOneWidget);

      // Outra navegação (como o retorno da web) não pula esta etapa.
      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.byType(UpdatePasswordPage), findsOneWidget);

      await submit(tester, '123', '123');
      expect(find.text('Use pelo menos 6 caracteres'), findsOneWidget);
      await submit(tester, 'segredo1', 'segredo2');
      expect(find.text('As senhas não coincidem'), findsOneWidget);
      expect(auth.passwords, isEmpty);

      await submit(tester, 'segredo1', 'segredo1');
      expect(auth.passwords, ['segredo1']);
      expect(find.text('tela /home'), findsOneWidget);
      expect(find.text('Senha atualizada com sucesso!'), findsOneWidget);
    });

    testWidgets('erro aparece em português e permite repetir', (tester) async {
      auth.passwordError = const AuthApiException(
        'New password should be different from the old password.',
        statusCode: '422',
        code: 'same_password',
      );
      await pumpApp(tester, auth, voting);
      auth.events.add(recovery);
      await tester.pumpAndSettle();
      await submit(tester, 'segredo1', 'segredo1');
      expect(
        find.text('A nova senha precisa ser diferente da atual.'),
        findsOneWidget,
      );
      expect(find.byType(UpdatePasswordPage), findsOneWidget);
    });

    testWidgets('dá para deixar para depois', (tester) async {
      await pumpApp(tester, auth, voting);
      auth.events.add(recovery);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agora não'));
      await tester.pumpAndSettle();
      expect(find.text('tela /home'), findsOneWidget);
    });
  });

  group('login por link', () {
    testWidgets('registra o voto escolhido antes do login, uma vez só', (
      tester,
    ) async {
      await PendingVoteStore().save(vote);
      await pumpApp(tester, auth, voting, initial: '/');
      auth.events.add(signedIn);
      await tester.pumpAndSettle();

      expect(voting.votes, ['a1']);
      expect(find.text('tela /home'), findsOneWidget);
      expect(
        find.textContaining('voto registrado para Trojan'),
        findsOneWidget,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('chosen_athletic_name'), 'Trojan');
      expect(await PendingVoteStore().read(), isNull);

      auth.events.add(signedIn);
      await tester.pumpAndSettle();
      expect(voting.votes, ['a1']);
    });

    testWidgets('sem internet o voto fica guardado e dá para repetir', (
      tester,
    ) async {
      voting.failures = 1;
      await PendingVoteStore().save(vote);
      await pumpApp(tester, auth, voting, initial: '/');
      auth.events.add(signedIn);
      await tester.pumpAndSettle();
      expect(find.textContaining('voto não foi registrado'), findsOneWidget);
      expect(await PendingVoteStore().read(), vote);

      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();
      expect(voting.votes, ['a1']);
    });

    testWidgets('login com senha não mexe no voto guardado', (tester) async {
      auth.passwordLogin = true;
      await PendingVoteStore().save(vote);
      await pumpApp(tester, auth, voting, initial: '/login');
      auth.events.add(signedIn);
      await tester.pumpAndSettle();
      expect(voting.votes, isEmpty);
      expect(find.text('tela /login'), findsOneWidget);
    });

    testWidgets('link vencido ou de outro aparelho é explicado', (
      tester,
    ) async {
      await pumpApp(tester, auth, voting);
      auth.events.addError(
        const AuthException(
          'Email link is invalid or has expired',
          statusCode: 'otp_expired',
          code: 'access_denied',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('expirou ou já foi usado'), findsOneWidget);

      auth.events.addError(
        const AuthException(
          'Code verifier could not be found in local storage.',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('mesmo aparelho'), findsOneWidget);
    });

    testWidgets('falha ao renovar a sessão não vira aviso de link', (
      tester,
    ) async {
      await pumpApp(tester, auth, voting);
      auth.events.addError(AuthRetryableFetchException());
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  test('voto guardado há mais de um dia é ignorado', () async {
    await PendingVoteStore().save(vote);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      PendingVoteStore.savedAtKey,
      DateTime.now().subtract(const Duration(days: 2)).millisecondsSinceEpoch,
    );
    expect(await PendingVoteStore().read(), isNull);
  });
}
