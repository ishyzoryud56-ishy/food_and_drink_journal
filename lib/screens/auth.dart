import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/diary.dart';
import '../state/journal.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  final email = TextEditingController(), password = TextEditingController();
  bool registering = false, busy = false, hide = true;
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
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address) ||
        password.text.isEmpty ||
        (registering && password.text.length < 6)) {
      setState(() => error =
          'Enter a valid email and password. New passwords need at least six characters.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (registering) {
        await auth.createUserWithEmailAndPassword(
            email: address, password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(
            email: address, password: password.text);
      }
    } catch (e) {
      if (mounted) setState(() => error = explainError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const DiaryCover('Food & Drink Journal',
                                'Your meals, drinks and daily notes.'),
                            const SizedBox(height: 24),
                            Text(
                                registering
                                    ? 'Create your journal'
                                    : 'Open your journal',
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 16),
                            TextField(
                                controller: email,
                                keyboardType: TextInputType.emailAddress,
                                decoration:
                                    const InputDecoration(labelText: 'Email')),
                            const SizedBox(height: 12),
                            TextField(
                                controller: password,
                                obscureText: hide,
                                onSubmitted: (_) => submit(),
                                decoration: InputDecoration(
                                    labelText: 'Password',
                                    suffixIcon: IconButton(
                                        tooltip: hide
                                            ? 'Show password'
                                            : 'Hide password',
                                        icon: Icon(hide
                                            ? Icons.visibility
                                            : Icons.visibility_off),
                                        onPressed: () =>
                                            setState(() => hide = !hide)))),
                            if (error != null)
                              Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(error!,
                                      style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .error))),
                            const SizedBox(height: 16),
                            FilledButton(
                                onPressed: busy ? null : submit,
                                child: Text(busy
                                    ? 'Please wait…'
                                    : registering
                                        ? 'Create account'
                                        : 'Sign in')),
                            TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                          registering = !registering;
                                          error = null;
                                        }),
                                child: Text(registering
                                    ? 'Already registered? Sign in'
                                    : 'Create an account'))
                          ]))))));
}
