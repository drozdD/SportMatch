import 'package:flutter/material.dart';

import '../../core/widgets/nav_fab.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(child: Text('Szczegóły wydarzenia - do wdrożenia')),
      ),
      floatingActionButton: NavFab(),
    );
  }
}
