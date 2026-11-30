import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../core/widgets/sport_icon.dart';
import '../../models/event_model.dart';
import '../../repositories/event_repository.dart';
import '../../repositories/user_repository.dart';

/// Map of active, not yet finished events: one tappable sport icon per event, opening its detail screen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _myLocation = false;
  final _events = EventRepository().watchActiveEvents();
  final _icons =
      <
        String,
        BitmapDescriptor
      >{}; // sport id (or '' for custom sports) -> round marker

  /// Loads a marker bitmap once per sport; markers use the default pin until it arrives.
  Future<void> _loadIcon(String key, ColorScheme scheme) async {
    _icons[key] = BitmapDescriptor
        .defaultMarker; // placeholder so it is requested only once
    try {
      final bytes = await sportMarkerBytes(
        key,
        background: scheme.primary,
        foreground: scheme.onPrimary,
      );
      _icons[key] = BitmapDescriptor.bytes(bytes, width: 44, height: 44);
      if (mounted) setState(() {});
    } catch (_) {
      // keeps the default pin
    }
  }

  Set<Marker> _markers(List<Event> events, ColorScheme scheme) {
    final now = DateTime.now();
    return {
      for (final e in events)
        if (e.endTime.isAfter(now))
          Marker(
            markerId: MarkerId(e.id),
            position: LatLng(
              e.venueLocation.latitude,
              e.venueLocation.longitude,
            ),
            icon: _iconFor(e.sport, scheme),
            infoWindow: InfoWindow(title: e.title),
            onTap: () =>
                Navigator.pushNamed(context, '/event', arguments: e.id),
          ),
    };
  }

  BitmapDescriptor _iconFor(String sport, ColorScheme scheme) {
    final key = AppConstants.sports.containsKey(sport) ? sport : '';
    if (!_icons.containsKey(key)) _loadIcon(key, scheme);
    return _icons[key] ?? BitmapDescriptor.defaultMarker;
  }

  @override
  void initState() {
    super.initState();
    _askLocation();
    UserRepository().syncVerified().catchError(
      (_) => false,
    ); // picks up a link clicked since last launch
  }

  Future<void> _askLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final ok =
          perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always;
      if (mounted && ok) setState(() => _myLocation = true);
    } catch (_) {
      // Location is optional; the map works without it.
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Stack(
        children: [
          StreamBuilder<List<Event>>(
            stream: _events,
            builder: (context, snap) => GoogleMap(
              markers: _markers(snap.data ?? const [], scheme),
              initialCameraPosition: const CameraPosition(
                target: LatLng(AppConstants.krakowLat, AppConstants.krakowLng),
                zoom: 12,
              ),
              myLocationEnabled: _myLocation,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    'SportMatch',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: scheme.primary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: const NavFab(),
    );
  }
}
