import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/chat_service.dart';
import 'services/notification_inbox_service.dart';
import 'services/notification_service.dart';
import 'services/workout_service.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation.dart';
import 'screens/setup_screen.dart';
import 'screens/verify_email_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables
  await dotenv.load(fileName: '.env');

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  // Initialize auth — check for persisted login session
  final authService = AuthService();
  await authService.init();

  // Load dark mode preference and set up theme notifier
  final themeNotifier = ThemeNotifier();
  await authService.loadPreferences();
  themeNotifier.setDarkMode(authService.darkModeEnabled);

  // Initialize local notifications
  await NotificationService().init();

  runApp(FitnessAIApp(authService: authService, themeNotifier: themeNotifier));
}

/// Global route observer used by HomeScreen to refresh its data whenever a
/// pushed route (e.g. WorkoutDetailScreen) pops back to it.
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

class FitnessAIApp extends StatelessWidget {
  final AuthService authService;
  final ThemeNotifier themeNotifier;

  const FitnessAIApp({
    super.key,
    required this.authService,
    required this.themeNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider.value(value: themeNotifier),
        ChangeNotifierProvider(create: (_) => ChatService()),
        ChangeNotifierProxyProvider<AuthService, WorkoutService>(
          create: (_) => WorkoutService(),
          update: (_, auth, workoutService) {
            workoutService!.setUser(auth.currentUser?.uid);
            return workoutService;
          },
        ),
        ChangeNotifierProxyProvider<AuthService, NotificationInboxService>(
          create: (_) => NotificationInboxService(),
          update: (_, auth, inbox) {
            inbox!.setUser(auth.currentUser?.uid);
            return inbox;
          },
        ),
      ],
      child: Consumer<ThemeNotifier>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'iFitness',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: theme.themeMode,
            navigatorObservers: [routeObserver],
            home: _getStartScreen(),
          );
        },
      ),
    );
  }

  Widget _getStartScreen() {
    if (!authService.isLoggedIn) {
      return const LoginScreen();
    }
    // User is logged in — gate on email verification first
    if (!authService.isEmailVerified) {
      return const VerifyEmailScreen();
    }
    // Then check if setup is complete
    final user = authService.currentUser!;
    if (!user.hasCompletedSetup) {
      return const SetupScreen();
    }
    return const MainNavigation();
  }
}
