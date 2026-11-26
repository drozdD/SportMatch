import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../repositories/user_repository.dart';
import 'success_snack.dart';

/// Shown only while the signed-in email account is unverified. Hidden for verified users (incl. Google).
class VerificationBanner extends StatefulWidget {
  /// Called after a successful re-check so the parent can rebuild.
  final VoidCallback? onVerified;
  const VerificationBanner({super.key, this.onVerified});

  @override
  State<VerificationBanner> createState() => _VerificationBannerState();
}

class _VerificationBannerState extends State<VerificationBanner> {
  bool _busy = false;

  Future<void> _resend() async {
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (mounted) showSuccessSnack(context, 'Wysłaliśmy link weryfikacyjny');
    } on FirebaseAuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nie udało się wysłać: ${e.message}')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      final ok = await UserRepository().syncVerified();
      if (!mounted) return;
      if (ok) {
        showSuccessSnack(context, 'Konto zweryfikowane');
        widget.onVerified?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email nie jest jeszcze potwierdzony')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Błąd: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser?.emailVerified ?? true) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Zweryfikuj adres email', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Kliknij link z maila, aby dodawać miejsca i wydarzenia.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(onPressed: _busy ? null : _check, child: const Text('Już kliknąłem')),
                OutlinedButton(onPressed: _busy ? null : _resend, child: const Text('Wyślij ponownie')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
