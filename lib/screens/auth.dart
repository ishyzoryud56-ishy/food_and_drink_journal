import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../state/journal.dart';
import '../widgets/diary.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();

  bool registering = false;
  bool busy = false;
  bool hide = true;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;

    final address = email.text.trim();
    final enteredPassword = password.text;
    final creatingAccount = registering;
    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

    if (!emailPattern.hasMatch(address)) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }

    if (enteredPassword.isEmpty) {
      setState(() => error = 'Enter your password.');
      return;
    }

    if (creatingAccount && enteredPassword.length < 6) {
      setState(() => error = 'Use at least six characters for your password.');
      return;
    }

    // The authentication screen can close as soon as Firebase signs in.
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      busy = true;
      error = null;
    });

    try {
      final auth = FirebaseAuth.instance;

      if (creatingAccount) {
        await auth.createUserWithEmailAndPassword(
          email: address,
          password: enteredPassword,
        );
      } else {
        await auth.signInWithEmailAndPassword(
          email: address,
          password: enteredPassword,
        );
      }

      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              creatingAccount
                  ? 'Account created. Welcome to your journal!'
                  : 'Signed in. Welcome back!',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = explainError(e));
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const DiaryCover(
                    'Food & Drink Journal',
                    'Your meals, drinks and daily notes.',
                  ),
                  const SizedBox(height: 24),
                  Text(
                    registering ? 'Create your journal' : 'Open your journal',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: password,
                    obscureText: hide,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        tooltip: hide ? 'Show password' : 'Hide password',
                        icon: Icon(
                          hide ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => hide = !hide),
                      ),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(
                      busy
                          ? 'Please wait…'
                          : registering
                              ? 'Create account'
                              : 'Sign in',
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            setState(() {
                              registering = !registering;
                              error = null;
                            });
                          },
                    child: Text(
                      registering
                          ? 'Already registered? Sign in'
                          : 'Create an account',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
