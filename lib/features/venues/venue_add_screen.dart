import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/foundation.dart' show Factory;
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../core/widgets/sports_picker.dart';
import '../../core/widgets/success_snack.dart';
import '../../core/widgets/verification_banner.dart';
import '../../models/venue_model.dart';
import '../../repositories/venue_repository.dart';
import '../../utils/validation_utils.dart';

class VenueAddScreen extends StatefulWidget {
  const VenueAddScreen({super.key});

  @override
  State<VenueAddScreen> createState() => _VenueAddScreenState();
}

class _VenueAddScreenState extends State<VenueAddScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _price = TextEditingController(text: '0');
  final _phone = TextEditingController();
  final _capacity = TextEditingController(text: '10');
  VenueType _type = VenueType.outdoor;
  List<String> _sports = [];
  LatLng? _pin;
  GoogleMapController? _map;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _address, _price, _phone, _capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  void _snack(String t) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _findAddress() async {
    final q = _address.text.trim();
    if (q.isEmpty) return _snack('Wpisz adres');
    try {
      final r = await locationFromAddress(q.toLowerCase().contains('kraków') ? q : '$q, Kraków');
      if (r.isEmpty) return _snack('Nie znaleziono adresu');
      final p = LatLng(r.first.latitude, r.first.longitude);
      setState(() => _pin = p);
      _map?.animateCamera(CameraUpdate.newLatLngZoom(p, 15));
    } catch (_) {
      _snack('Nie znaleziono adresu');
    }
  }

  Future<void> _save() async {
    if (!(FirebaseAuth.instance.currentUser?.emailVerified ?? false)) return _snack('Zweryfikuj email, aby dodać miejsce');
    if (!_formKey.currentState!.validate()) return;
    if (_pin == null) return _snack('Zaznacz miejsce na mapie');
    if (_sports.isEmpty) return _snack('Wybierz co najmniej jeden sport');
    setState(() => _saving = true);
    try {
      await VenueRepository().createVenue(Venue(
        id: '',
        name: _name.text.trim(),
        type: _type,
        sport: _sports,
        address: _address.text.trim(),
        city: AppConstants.defaultCity,
        location: LocationPoint(latitude: _pin!.latitude, longitude: _pin!.longitude),
        capacity: int.parse(_capacity.text),
        pricePerHour: double.parse(_price.text.replaceAll(',', '.')),
        contactPhone: _phone.text.trim(),
        amenities: const [],
        photos: const [],
        createdBy: FirebaseAuth.instance.currentUser!.uid,
        createdAt: DateTime.now(),
        verified: false,
        rating: 0,
        reviewCount: 0,
      ));
      if (!mounted) return;
      showSuccessSnack(context, 'Miejsce dodane');
      Navigator.pop(context);
    } catch (e) {
      _snack('Nie udało się zapisać miejsca: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const NavFab(),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
            children: [
              Text('Dodaj miejsce', style: Theme.of(context).textTheme.headlineSmall),
              VerificationBanner(onVerified: () => setState(() {})),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nazwa'),
                validator: (v) => ValidationUtils.isValidName(v ?? '') ? null : 'Podaj nazwę (min. 2 znaki)',
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final t in VenueType.values)
                    ChoiceChip(label: Text(t.label), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
                ],
              ),
              const SizedBox(height: 16),
              SportsPicker(value: _sports, onChanged: (v) => setState(() => _sports = v)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'Adres'),
                validator: (v) => (v ?? '').trim().length >= 3 ? null : 'Podaj adres',
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _findAddress,
                icon: const Icon(Icons.search),
                label: const Text('Znajdź adres na mapie'),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: GoogleMap(
                    initialCameraPosition: const CameraPosition(
                      target: LatLng(AppConstants.krakowLat, AppConstants.krakowLng),
                      zoom: 12,
                    ),
                    onMapCreated: (c) => _map = c,
                    onTap: (p) => setState(() => _pin = p),
                    markers: {if (_pin != null) Marker(markerId: const MarkerId('pin'), position: _pin!)},
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    myLocationButtonEnabled: false,
                    // Lets the map take drags inside the ListView.
                    gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())},
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Dotknij mapy, aby ustawić pinezkę'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _price,
                decoration: const InputDecoration(labelText: 'Cena za godzinę (zł)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final p = double.tryParse((v ?? '').replaceAll(',', '.'));
                  return p != null && p >= 0 ? null : 'Podaj cenę (0 = bezpłatne)';
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _capacity,
                decoration: const InputDecoration(labelText: 'Pojemność (osób)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final c = int.tryParse(v ?? '');
                  return c != null && c > 0 ? null : 'Podaj liczbę osób';
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Telefon (opcjonalnie)'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: const Text('Zapisz miejsce'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
