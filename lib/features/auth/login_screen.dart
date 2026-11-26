import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/widgets/success_snack.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/user_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoggingIn = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    try {
      if (_isLoggingIn) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text,
          password: _passwordController.text,
        );
        await cred.user!.sendEmailVerification();
      }
      await UserRepository().ensureUserDoc(FirebaseAuth.instance.currentUser!);
      await UserRepository().syncVerified();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Błąd logowania: ${e.message}')),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    try {
      final result = await AuthRepository().signInWithGoogle();
      if (result == null || !mounted) return; // user cancelled
      await UserRepository().ensureUserDoc(result.user!);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Błąd logowania przez Google: $e')),
      );
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (!_isValidEmail(email)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Wpisz poprawny adres email, aby zresetować hasło')),
      );
      return;
    }
    try {
      await AuthRepository().sendPasswordResetEmail(email);
      // Firebase answers the same for unknown emails (enumeration protection), so keep the wording neutral.
      if (!mounted) return;
      showSuccessSnack(context, 'Jeśli konto istnieje, wysłaliśmy link do resetu hasła');
    } on FirebaseAuthException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Błąd resetu hasła: ${e.message}')),
      );
    }
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  bool _isValidPassword(String password) {
    return password.length >= 6;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'SportMatch',
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              _isLoggingIn ? 'Logowanie' : 'Rejestracja',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (value) =>
                  value != null && !_isValidEmail(value)
                      ? 'Nieprawidłowy adres email'
                      : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              decoration: const InputDecoration(labelText: 'Hasło'),
              obscureText: true,
              validator: (value) =>
                  value != null && !_isValidPassword(value)
                      ? 'Hasło musi mieć min. 6 znaków'
                      : null,
            ),
            if (_isLoggingIn)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _resetPassword,
                  child: const Text('Zapomniałem hasła'),
                ),
              ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _signIn,
              child: Text(_isLoggingIn ? 'Zaloguj się' : 'Zarejestruj się'),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _signInWithGoogle,
              icon: const Icon(Icons.login),
              label: const Text('Zaloguj się przez Google'),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() => _isLoggingIn = !_isLoggingIn),
              child: Text(_isLoggingIn ? 'Nie masz konta? Zarejestruj się' : 'Masz konto? Zaloguj się'),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }
}