import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../core/widgets/success_snack.dart';
import '../../models/user_model.dart';
import '../../repositories/user_repository.dart';
import '../../utils/validation_utils.dart';

const _genderLabels = {'male': 'Mężczyzna', 'female': 'Kobieta', 'other': 'Inna'};

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = UserRepository();
  final _uid = FirebaseAuth.instance.currentUser!.uid;
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _customSportController = TextEditingController();

  bool _editing = false;
  bool _saving = false;
  String _gender = 'other';
  List<String> _sports = [];
  XFile? _newPhoto;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _customSportController.dispose();
    super.dispose();
  }

  void _startEditing(AppUser user) {
    _nameController.text = user.displayName;
    _ageController.text = user.age > 0 ? '${user.age}' : '';
    _gender = user.gender;
    _sports = List.of(user.sports);
    _newPhoto = null;
    setState(() => _editing = true);
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
    if (file != null) setState(() => _newPhoto = file);
  }

  void _addCustomSport() {
    final text = _customSportController.text.trim();
    if (text.length < 2 || text.length > 30) {
      _snack('Nazwa sportu: 2-30 znaków');
      return;
    }
    final lower = text.toLowerCase();
    final taken = _sports.any((s) => AppConstants.sportLabel(s).toLowerCase() == lower) ||
        AppConstants.sports.values.any((l) => l.toLowerCase() == lower);
    if (taken) {
      _snack('Ten sport jest już na liście');
      return;
    }
    setState(() {
      _sports.add(text);
      _customSportController.clear();
    });
  }

  Future<void> _save(AppUser user) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final photoURL = _newPhoto == null ? null : await _repo.uploadAvatar(_uid, _newPhoto!);
      await _repo.updateProfile(
        _uid,
        displayName: _nameController.text.trim(),
        gender: _gender,
        age: int.parse(_ageController.text),
        sports: _sports,
        photoURL: photoURL,
      );
      if (!mounted) return;
      setState(() => _editing = false);
      showSuccessSnack(context, 'Profil zapisany');
    } catch (e) {
      _snack('Nie udało się zapisać profilu: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  ImageProvider? _avatarImage(AppUser user) {
    if (_editing && _newPhoto != null) return FileImage(File(_newPhoto!.path));
    if (user.photoURL.isNotEmpty) return CachedNetworkImageProvider(user.photoURL);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _repo.watchUser(_uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: SafeArea(child: Center(child: Text('Błąd ładowania profilu: ${snapshot.error}'))),
            floatingActionButton: const NavFab(),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          return Scaffold(
            body: const SafeArea(child: Center(child: CircularProgressIndicator())),
            floatingActionButton: const NavFab(),
          );
        }
        return Scaffold(
          floatingActionButton: const NavFab(),
          body: SafeArea(
            child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96), // bottom room for the FAB menu
            children: [
              Text(
                _editing ? 'Edytuj profil' : 'Profil',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),
              Center(
                child: GestureDetector(
                  onTap: _editing ? _pickPhoto : null,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 56,
                        backgroundImage: _avatarImage(user),
                        child: _avatarImage(user) == null ? const Icon(Icons.person, size: 48) : null,
                      ),
                      if (_editing)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            child: Icon(Icons.edit, size: 18, color: Theme.of(context).colorScheme.onPrimary),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _editing ? _buildForm(user) : _buildView(user),
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildView(AppUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            user.displayName.isEmpty ? 'Uzupełnij profil' : user.displayName,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        Center(child: Text(user.email)),
        const SizedBox(height: 24),
        ListTile(
          leading: const Icon(Icons.cake),
          title: Text(user.age > 0 ? '${user.age} lat' : 'Brak wieku'),
        ),
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(_genderLabels[user.gender] ?? _genderLabels['other']!),
        ),
        const SizedBox(height: 8),
        Text('Sporty', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        user.sports.isEmpty
            ? const Text('Nie wybrano sportów')
            : Wrap(
                spacing: 8,
                children: [for (final s in user.sports) Chip(label: Text(AppConstants.sportLabel(s)))],
              ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: () => _startEditing(user),
          icon: const Icon(Icons.edit),
          label: const Text('Edytuj profil'),
        ),
      ],
    );
  }

  Widget _buildForm(AppUser user) {
    final available = AppConstants.sports.entries.where((e) => !_sports.contains(e.key)).toList();
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Imię i nazwisko'),
            validator: (v) => ValidationUtils.isValidName(v ?? '') ? null : 'Podaj imię (min. 2 znaki)',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _ageController,
            decoration: const InputDecoration(labelText: 'Wiek'),
            keyboardType: TextInputType.number,
            validator: (v) {
              final age = int.tryParse(v ?? '');
              return age != null && age >= 13 && age <= 100 ? null : 'Wiek: 13-100';
            },
          ),
          const SizedBox(height: 16),
          Text('Płeć', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in _genderLabels.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _gender == e.key,
                  onSelected: (_) => setState(() => _gender = e.key),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('Sporty', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Wybierz sport z listy'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: null, // always reset: the picked sport moves to the chips below
                isDense: true,
                isExpanded: true,
                items: [
                  for (final e in available) DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _sports.add(v!)),
              ),
            ),
          ),
          if (_sports.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final s in _sports)
                  InputChip(
                    label: Text(AppConstants.sportLabel(s)),
                    onDeleted: () => setState(() => _sports.remove(s)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customSportController,
                  decoration: const InputDecoration(labelText: 'Dodaj własny sport'),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addCustomSport(),
                ),
              ),
              IconButton(onPressed: _addCustomSport, icon: const Icon(Icons.add)),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _saving ? null : () => _save(user),
            icon: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.check),
            label: const Text('Zapisz'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _saving ? null : () => setState(() => _editing = false),
            child: const Text('Anuluj'),
          ),
        ],
      ),
    );
  }
}
