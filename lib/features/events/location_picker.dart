import 'dart:async';

import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants/app_constants.dart';
import '../../core/places_service.dart';
import '../../models/venue_model.dart';
import '../../repositories/venue_repository.dart';

/// Where an event takes place. Maps 1:1 to Event.venueId / venueName / venueLocation.
/// venueId is null for a custom (searched) location; no venue document is ever created for it.
class EventLocation {
  final String? venueId;
  final String name;
  final LocationPoint point;
  const EventLocation({this.venueId, required this.name, required this.point});
}

enum _Mode { venue, custom }

/// Pick an event location: a curated venue on the map, or any address (search -> drag the pin -> confirm).
class LocationPicker extends StatefulWidget {
  /// Called with the chosen location, or null when the selection was cleared (mode switch, pin moved).
  final ValueChanged<EventLocation?> onChanged;
  const LocationPicker({super.key, required this.onChanged});

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  static const _krakow = LatLng(AppConstants.krakowLat, AppConstants.krakowLng);

  final _repo = VenueRepository();
  final _address = TextEditingController();
  GoogleMapController? _map;
  _Mode _mode = _Mode.venue;
  Venue? _venue;
  LatLng? _pin;
  bool _confirmed = false;
  bool _resolving = false;
  final _places = PlacesService();
  String _session = PlacesService.newSession();
  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = const [];
  String? _googleAddress; // formatted address of the picked suggestion, fallback for _confirm

  @override
  void dispose() {
    _debounce?.cancel();
    _address.dispose();
    super.dispose();
  }

  void _snack(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  void _setMode(_Mode m) {
    setState(() {
      _mode = m;
      _venue = null;
      _confirmed = false;
    });
    widget.onChanged(null);
  }

  void _movePin(LatLng p) {
    setState(() {
      _pin = p;
      _confirmed = false;
    });
    widget.onChanged(null); // must be confirmed again
  }

  void _onTyping(String text) {
    _debounce?.cancel();
    _googleAddress = null;
    if (text.trim().length < 3 || !_places.available) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final result = await _places.autocomplete(text.trim(), _session);
      if (mounted && text == _address.text) setState(() => _suggestions = result);
    });
  }

  Future<void> _pickSuggestion(PlaceSuggestion s) async {
    FocusManager.instance.primaryFocus?.unfocus();
    _address.text = s.text;
    setState(() => _suggestions = const []);
    final d = await _places.details(s.placeId, _session);
    _session = PlacesService.newSession(); // the session ends with the details call
    if (d == null) return _search(); // fall back to the phone geocoder on the picked text
    _googleAddress = d.address;
    final p = LatLng(d.latitude, d.longitude);
    _movePin(p);
    _map?.animateCamera(CameraUpdate.newLatLngZoom(p, 17));
  }

  /// "street nr, postal city" from the pin via the phone's reverse geocoder; null when it returns nothing usable.
  Future<String?> _officialAddress(LatLng p) async {
    try {
      final m = (await placemarkFromCoordinates(p.latitude, p.longitude)).first;
      final street = (m.thoroughfare ?? '').isNotEmpty
          ? [m.thoroughfare, m.subThoroughfare].where((e) => e != null && e.isNotEmpty).join(' ')
          : (m.street ?? '');
      final city = [m.postalCode, m.locality].where((e) => e != null && e.isNotEmpty).join(' ');
      final full = [street, city].where((e) => e.isNotEmpty).join(', ');
      return full.isEmpty ? null : full;
    } catch (_) {
      return null;
    }
  }

  Future<void> _search() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _suggestions = const []);
    final q = _address.text.trim();
    if (q.isEmpty) return _snack('Wpisz adres');
    try {
      final r = await locationFromAddress(q.toLowerCase().contains('kraków') ? q : '$q, Kraków');
      if (r.isEmpty) return _snack('Nie znaleziono adresu');
      final p = LatLng(r.first.latitude, r.first.longitude);
      _movePin(p);
      _map?.animateCamera(CameraUpdate.newLatLngZoom(p, 16));
    } catch (_) {
      _snack('Nie znaleziono adresu');
    }
  }

  Future<void> _confirm() async {
    final p = _pin!;
    setState(() => _resolving = true);
    // Official address: reverse-geocoded pin > Google's formatted address > what the user typed.
    final typed = _address.text.trim();
    final name = await _officialAddress(p) ?? _googleAddress ?? (typed.isEmpty ? 'Wybrane miejsce' : typed);
    if (!mounted) return;
    _address.text = name;
    setState(() {
      _resolving = false;
      _confirmed = true;
    });
    widget.onChanged(EventLocation(name: name, point: LocationPoint(latitude: p.latitude, longitude: p.longitude)));
  }

  void _selectVenue(Venue v) {
    setState(() => _venue = v);
    widget.onChanged(EventLocation(venueId: v.id, name: v.name, point: v.location));
  }

  Widget _mapBox(Set<Marker> markers, {ArgumentCallback<LatLng>? onTap}) {
    return SizedBox(
      height: 260,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GoogleMap(
          initialCameraPosition: const CameraPosition(target: _krakow, zoom: 12),
          onMapCreated: (c) => _map = c,
          onTap: onTap,
          markers: markers,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          myLocationButtonEnabled: false,
          // Lets the map take drags inside the scrolling form.
          gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lokalizacja', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Center(
          child: SegmentedButton<_Mode>(
            segments: const [
              ButtonSegment(value: _Mode.venue, label: Text('Z listy miejsc')),
              ButtonSegment(value: _Mode.custom, label: Text('Własny adres')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => _setMode(s.first),
          ),
        ),
        const SizedBox(height: 12),
        if (_mode == _Mode.venue) _buildVenueMode() else _buildCustomMode(),
      ],
    );
  }

  Widget _buildVenueMode() {
    return StreamBuilder<List<Venue>>(
      stream: _repo.watchVenues(),
      builder: (context, snapshot) {
        final venues = snapshot.data ?? const <Venue>[];
        final markers = {
          for (final v in venues)
            Marker(
              markerId: MarkerId(v.id),
              position: LatLng(v.location.latitude, v.location.longitude),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                v.id == _venue?.id ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueViolet,
              ),
              onTap: () => _selectVenue(v),
            ),
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _mapBox(markers),
            const SizedBox(height: 8),
            if (snapshot.hasError)
              Text('Błąd ładowania miejsc: ${snapshot.error}')
            else if (_venue == null)
              const Text('Dotknij pinezki miejsca na mapie')
            else
              Card(
                child: ListTile(
                  leading: const Icon(Icons.place),
                  title: Text(_venue!.name),
                  subtitle: Text('${_venue!.type.label} · ${_venue!.address}'),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCustomMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'Adres'),
                textInputAction: TextInputAction.search,
                onChanged: _onTyping,
                onSubmitted: (_) => _search(),
              ),
            ),
            IconButton(tooltip: 'Szukaj adresu', onPressed: _search, icon: const Icon(Icons.search)),
          ],
        ),
        if (_suggestions.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                for (final s in _suggestions)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(s.text),
                    onTap: () => _pickSuggestion(s),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        _mapBox(
          {
            if (_pin != null)
              Marker(
                markerId: const MarkerId('pin'),
                position: _pin!,
                draggable: true,
                onDragEnd: (p) {
                  _googleAddress = null; // pin moved: the suggestion's address no longer applies
                  _movePin(p);
                },
              ),
          },
          onTap: (p) {
            _googleAddress = null;
            _movePin(p);
          },
        ),
        const SizedBox(height: 8),
        Text(_pin == null ? 'Wyszukaj adres lub dotknij mapy, potem przeciągnij pinezkę' : 'Przeciągnij pinezkę, aby dopracować miejsce'),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pin == null || _confirmed || _resolving ? null : _confirm,
          icon: _resolving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(_confirmed ? Icons.check_circle : Icons.check),
          label: Text(_confirmed ? 'Lokalizacja potwierdzona' : 'Potwierdź lokalizację'),
        ),
      ],
    );
  }
}
