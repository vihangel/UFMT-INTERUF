import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:interufmt/core/config/url_strategy.dart';
import 'package:interufmt/firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:interufmt/features/landing/branding_screen.dart';
import 'core/config/environment.dart';
import 'core/data/services/local_storage_service.dart';
import 'core/di/app_module.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/session_listener.dart';

final navigatorKey = GlobalKey<NavigatorState>();
final _messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  configureUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR', null);

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Environment.init();
  final providers = await AppModule.init();
  final localStorageService = LocalStorageService();
  final chosenAthletic = await localStorageService.getChosenAthleticName();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // O Crashlytics não tem suporte a web.
  if (!kIsWeb) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  runApp(
    MultiProvider(
      providers: providers,
      child: MyApp(initialRoute: chosenAthletic != null ? '/home' : '/'),
    ),
  );
}

class MyApp extends StatefulWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  GoRouter? _router;
  late final Timer _brandingTimer;

  @override
  void initState() {
    super.initState();
    _brandingTimer = Timer(const Duration(seconds: 3), () {
      setState(() {
        _router = AppRoutes.getRouter(
          context,
          navigatorKey,
          widget.initialRoute,
        );
      });
    });
  }

  @override
  void dispose() {
    _brandingTimer.cancel();
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = _router;
    if (router == null) return const BrandingScreen();

    return MaterialApp.router(
      scaffoldMessengerKey: _messengerKey,
      builder: (context, child) => SessionListener(
        router: router,
        messengerKey: _messengerKey,
        child: child!,
      ),
      title: 'InterUFMT',
      theme: AppTheme.theme,
      routerConfig: router,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
    );
  }
}
