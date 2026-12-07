import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'repositories/journal_repository.dart';
import 'screens/auth_screen.dart';
import 'screens/shell_screen.dart';
import 'theme/app_theme.dart';
import 'viewmodels/discovery_viewmodel.dart';
import 'viewmodels/journal_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';

final messages = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? problem;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    problem =
        'Firebase could not start. Complete the configuration steps in SETUP.md, then rebuild the app.\n\n$e';
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeViewModel()),
        ChangeNotifierProvider(create: (_) => DiscoveryViewModel()),
      ],
      child: DiaryApp(problem: problem),
    ),
  );
}

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key, this.problem});

  final String? problem;

  void _showAppMessage(String message, {VoidCallback? onUndo}) {
    final messenger = messages.currentState;
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: onUndo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<ThemeViewModel?, ThemeMode>(
      (vm) => vm?.mode ?? ThemeMode.light,
    );

    return MaterialApp(
      title: 'Food and Drink Journal',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messages,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: problem != null
          ? Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: SelectableText(problem!),
                ),
              ),
            )
          : StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Scaffold(
                    body: Center(
                      child: Text(explainError(snapshot.error!)),
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                final user = snapshot.data;
                if (user == null) return const AuthScreen();

                final userKey = resolveUserDocKey(
                  uid: user.uid,
                  email: user.email,
                );
                return ChangeNotifierProvider(
                  key: ValueKey(userKey),
                  create: (_) => JournalViewModel(
                    JournalRepository(uid: user.uid, email: user.email),
                    _showAppMessage,
                  ),
                  child: const JournalNavigation(),
                );
              },
            ),
    );
  }
}

class JournalNavigation extends StatefulWidget {
  const JournalNavigation({super.key});

  @override
  State<JournalNavigation> createState() => _JournalNavigationState();
}

class _JournalNavigationState extends State<JournalNavigation> {
  final _routes = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<Object?>(
      onPopWithResult: (_) => _routes.currentState?.pop(),
      child: Navigator(
        key: _routes,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => const ShellScreen(),
        ),
      ),
    );
  }
}
