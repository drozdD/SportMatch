import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/widgets/nav_fab.dart';

enum VenueType { indoor, outdoor, flexible }

class VenueDetailScreen extends StatefulWidget {
  final String venueId;
  const VenueDetailScreen({required this.venueId, super.key});

  @override
  State<VenueDetailScreen> createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends State<VenueDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _priceController;
  LatLng? _location;
  VenueType? _type;
  final List<String> _sports = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _priceController = TextEditingController();
    _location = const LatLng(50.0647, 19.9450);
    _type = VenueType.flexible;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _selectLocation() async {
    // TODO: Implement location picker
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const NavFab(),
      body: SafeArea(
        child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96), // bottom room for the FAB menu
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dodaj miejsce', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nazwa miejsca'),
                validator: (value) =>
                    value != null && value.trim().isEmpty
                        ? 'Wymagana nazwa'
                        : null,
              ),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Adres'),
              ),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Cena za godzinę (PLN)'),
                keyboardType: TextInputType.number,
                validator: (value) => value != null && double.tryParse(value) == null
                    ? 'Wymana prawidłowa cena'
                    : null,
              ),
              ListTile(
                title: const Text('Wybierz lokalizację na mapie'),
                onTap: _selectLocation,
              ),
              DropdownButton<VenueType>(
                value: _type,
                items: VenueType.values
                    .map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(type.name),
                    ))
                    .toList(),
                onChanged: (newValue) {
                  setState(() => _type = newValue);
                },
              ),
              ..._sports.map((sport) => CheckboxListTile(
                title: Text(sport),
                value: _sports.contains(sport),
                onChanged: (value) {
                  setState(() {
                    if (value!) _sports.add(sport);
                    else _sports.remove(sport);
                  });
                },
              )),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {}, // TODO: save venue (venues feature)
                icon: const Icon(Icons.save),
                label: const Text('Zapisz miejsce'),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}