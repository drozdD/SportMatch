import 'package:flutter/material.dart';

import '../../core/widgets/nav_fab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const Center(child: Text('Ekran główny - mapa wydarzeń')),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'SportMatch',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: const NavFab(),
    );
  }
}
