import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/data/services/auth_service.dart';
import 'package:interufmt/core/theme/app_theme.dart';
import 'package:interufmt/core/utils/error_messages.dart';
import 'package:interufmt/features/escolha_atletica_page.dart';
import 'package:interufmt/features/users/account/account_page.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthService implements AuthService {
  FakeAuthService({this.loggedIn = true, this.failures = 0});

  bool loggedIn;
  int failures;
  int deletions = 0;

  @override
  bool get isAuthenticated => loggedIn;
  @override
  String? get userEmail => loggedIn ? 'ana@sou.ufmt.br' : null;
  @override
  Stream<AuthState> get onAuthStateChange => const Stream.empty();
  final links = <String>[];

  @override
  Future<void> signInWithMagicLink(String email) async {
    if (failures-- > 0) throw const UserAuthException('Email não permitido.');
    links.add(email);
  }

  @override
  Future<void> signOut() async => loggedIn = false;
  @override
  Future<void> deleteAccount() async {
    if (failures-- > 0) throw Exception('SocketException');
    deletions++;
    loggedIn = false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> pumpAccount(
  WidgetTester tester,
  FakeAuthService auth, {
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/conta',
    routes: [
      GoRoute(path: '/conta', builder: (_, _) => const AccountPage()),
      GoRoute(
        name: EscolhaAtleticaPage.routename,
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('tela inicial')),
      ),
    ],
  );
  await tester.pumpWidget(
    Provider<AuthService>.value(
      value: auth,
      child: MaterialApp.router(
        theme: AppTheme.theme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final openDialog = find.widgetWithText(OutlinedButton, 'Excluir conta');
final confirm = find.widgetWithText(FilledButton, 'Excluir conta');

Future<void> tapDelete(WidgetTester tester) async {
  await tester.ensureVisible(openDialog);
  await tester.pumpAndSettle();
  await tester.tap(openDialog);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'chosen_athletic_name': 'Trojan',
      'chosen_athletic_id': '1',
      'has_voted': true,
      'outra_chave': 'fica',
    });
  });

  testWidgets('excluir apaga a conta e os dados do aparelho', (tester) async {
    final auth = FakeAuthService();
    await pumpAccount(tester, auth);
    await tapDelete(tester);
    expect(auth.deletions, 0);

    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(auth.deletions, 1);
    expect(find.text('tela inicial'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'outra_chave'});
  });

  testWidgets('cancelar não apaga nada', (tester) async {
    final auth = FakeAuthService();
    await pumpAccount(tester, auth);
    await tapDelete(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(auth.deletions, 0);
    expect(find.text('ana@sou.ufmt.br'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('has_voted'), isTrue);
  });

  testWidgets('falha mantém a conta e permite repetir', (tester) async {
    final auth = FakeAuthService(failures: 1);
    await pumpAccount(tester, auth);
    await tapDelete(tester);
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(find.textContaining('Verifique sua internet'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('has_voted'), isTrue);

    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(auth.deletions, 1);
  });

  testWidgets('sem login oferece entrar e não mostra exclusão', (tester) async {
    final auth = FakeAuthService(loggedIn: false, failures: 1);
    await pumpAccount(tester, auth);
    final send = find.text('Receber link por e-mail');
    await tester.enterText(find.byType(TextField), ' ana@sou.ufmt.br ');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Email não permitido.'), findsOneWidget);

    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(auth.links, ['ana@sou.ufmt.br']);
    expect(find.textContaining('Link enviado'), findsOneWidget);
    expect(find.text('Excluir conta'), findsNothing);
    expect(find.text('Política de privacidade'), findsOneWidget);
  });

  testWidgets('cabe em tela pequena com fonte grande', (tester) async {
    await pumpAccount(tester, FakeAuthService(), scale: 2);
    await tester.scrollUntilVisible(openDialog, 100);
    await tapDelete(tester);
    expect(confirm, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
