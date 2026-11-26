import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/events/event_create_screen.dart';
import 'features/events/event_detail_screen.dart';
import 'features/profiles/profile_screen.dart';
import 'features/venues/venue_add_screen.dart';
import 'features/venues/venues_list_screen.dart';

class SportMatchApp extends StatelessWidget {
  const SportMatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SportMatch',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/event': (context) => const EventDetailScreen(),
        '/event/create': (context) => const EventCreateScreen(),
        '/venues': (context) => const VenuesListScreen(),
        '/venue/add': (context) => const VenueAddScreen(),
      },
    );
  }
}