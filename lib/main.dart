import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'core/routes/app_router.dart';
import 'core/services/notification_permission_service.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/local_walk_repository.dart';
import 'features/auth/presentation/auth_gate.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'en_US';

  Object? firebaseStartupError;
  var firebaseReady = false;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (error) {
    firebaseStartupError = error;
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => LocalWalkRepository(
        firebaseReady: firebaseReady,
        startupError: firebaseStartupError,
      ),
      child: const WalkWithMeApp(),
    ),
  );
}

class WalkWithMeApp extends StatelessWidget {
  const WalkWithMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Walk With Me',
      debugShowCheckedModeBanner: false,
      locale: const Locale('en', 'US'),
      supportedLocales: const [
        Locale('en', 'US'),
      ],
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      onGenerateRoute: AppRouter.generate,
      home: const _StartupNotificationPermissionGate(
        child: AuthGate(),
      ),
    );
  }
}

class _StartupNotificationPermissionGate extends StatefulWidget {
  final Widget child;

  const _StartupNotificationPermissionGate({
    required this.child,
  });

  @override
  State<_StartupNotificationPermissionGate> createState() =>
      _StartupNotificationPermissionGateState();
}

class _StartupNotificationPermissionGateState
    extends State<_StartupNotificationPermissionGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationPermissionService.requestOnStartup();
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
