import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'features/auth/login_page.dart';
import 'features/auth/pending_page.dart';
import 'features/auth/signup_page.dart';
import 'core/services/portal_database_service.dart';
import 'features/dashboard/portal_shell_page.dart';
import 'shared/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await _initializeFirebase();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFF4F5F7),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const MainApp());
}

Future<void> _initializeFirebase() async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.windows);
    return;
  }

  await Firebase.initializeApp();
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  static const startupRoute = '/startup';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: startupRoute,
      routes: {
        startupRoute: (context) => const _AppStartupGate(),
        LoginPage.routeName: (context) => const LoginPage(),
        SignupPage.routeName: (context) => const SignupPage(),
        PendingPage.routeName: (context) => const PendingPage(),
        PortalShellPage.routeName: (context) => const PortalShellPage(),
      },
    );
  }
}

class _AppStartupGate extends StatefulWidget {
  const _AppStartupGate();

  @override
  State<_AppStartupGate> createState() => _AppStartupGateState();
}

class _AppStartupGateState extends State<_AppStartupGate> {
  late final Future<PortalSignInResult> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = PortalDatabaseService.instance.restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PortalSignInResult>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const LoginPage();
        }

        final result = snapshot.data;
        switch (result?.status) {
          case PortalSignInStatus.approved:
            return const PortalShellPage();
          case PortalSignInStatus.pending:
            return const PendingPage();
          case PortalSignInStatus.declined:
          case PortalSignInStatus.invalidCredentials:
          case null:
            return const LoginPage();
        }
      },
    );
  }
}
