import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../models/venue_model.dart';
import '../../repositories/user_repository.dart';
import '../../repositories/venue_repository.dart';
import '../venues/venue_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = VenueRepository();
  bool _myLocation = false;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) _repo.seedIfEmpty().catchError((_) {}); // sample data; needs the venues rules published
    _askLocation();
    UserRepository().syncVerified().catchError((_) => false); // picks up a link clicked since last launch
  }

  Future<void> _askLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      final ok = perm == LocationPermission.whileInUse || perm == LocationPermission.always;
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
          StreamBuilder<List<Venue>>(
            stream: _repo.watchVenues(),
            builder: (context, snapshot) {
              final venues = snapshot.data ?? const <Venue>[];
              return GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: LatLng(AppConstants.krakowLat, AppConstants.krakowLng),
                  zoom: 12,
                ),
                myLocationEnabled: _myLocation,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                markers: {
                  for (final v in venues)
                    Marker(
                      markerId: MarkerId(v.id),
                      position: LatLng(v.location.latitude, v.location.longitude),
                      onTap: () => showVenueSheet(context, v),
                    ),
                },
              );
            },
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Text(
                    'SportMatch',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: scheme.primary),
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
