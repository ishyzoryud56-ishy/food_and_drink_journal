import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/journal_repository.dart';
import 'firebase_options.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'state/journal.dart';
import 'widgets/diary.dart';

final messages = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? problem;
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    problem =
        'Firebase could not start. Complete the configuration steps in SETUP.md, then rebuild the app.\n\n$e';
  }
  runApp(DiaryApp(problem: problem));
}

class DiaryApp extends StatelessWidget {
  const DiaryApp({super.key, this.problem});
  final String? problem;
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Food and Drink Journal',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messages,
      theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: paper,
          colorScheme: ColorScheme.fromSeed(seedColor: ink)
              .copyWith(primary: ink, secondary: rust),
          appBarTheme:
              const AppBarTheme(backgroundColor: paper, foregroundColor: ink),
          inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
      home: problem != null
          ? Scaffold(
              body: SafeArea(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: SelectableText(problem!))))
          : StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return Scaffold(
                      body: Center(child: Text(explainError(snapshot.error!))));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                      body: Center(child: CircularProgressIndicator()));
                }
                final user = snapshot.data;
                if (user == null) return const AuthScreen();
                return ChangeNotifierProvider(
                    key: ValueKey(user.uid),
                    create: (_) => Journal(
                        JournalRepository(user.uid),
                        (message) => messages.currentState
                            ?.showSnackBar(SnackBar(content: Text(message)))),
                    child: const JournalNavigation());
              }));
}

class JournalNavigation extends StatefulWidget {
  const JournalNavigation({super.key});
  @override
  State<JournalNavigation> createState() => _JournalNavigationState();
}

class _JournalNavigationState extends State<JournalNavigation> {
  final routes = GlobalKey<NavigatorState>();
  @override
  Widget build(BuildContext context) => NavigatorPopHandler<Object?>(
        onPopWithResult: (_) => routes.currentState?.pop(),
        child: Navigator(
            key: routes,
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => const HomeScreen())),
      );
}
