import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../core/widgets/sport_icon.dart';
import '../../core/widgets/verification_banner.dart';
import 'location_picker.dart';

class EventCreateScreen extends StatefulWidget {
  const EventCreateScreen({super.key});

  @override
  State<EventCreateScreen> createState() => _EventCreateScreenState();
}

class _EventCreateScreenState extends State<EventCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _playersController = TextEditingController(text: '2'); // single amount: min = max
  final _minParticipantsController = TextEditingController(text: '2');
  final _maxParticipantsController = TextEditingController();
  final _priceController = TextEditingController(text: '0');
  String _sportText = ''; // what is typed in the sport field; see _sportValue
  EventLocation? _location;
  bool _minMax = false; // false: one amount of players; true: separate min / optional max
  bool _isRecurring = false;
  String _recurrenceType = 'tygodniowe';

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _playersController.dispose();
    _minParticipantsController.dispose();
    _maxParticipantsController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// Stored sport: the predefined id when the text equals a known label, otherwise the custom text
  /// (same convention as users.sports / AppConstants.sportLabel). Used when saving events is built.
  // ignore: unused_element
  String get _sportValue {
    final text = _sportText.trim();
    final lower = text.toLowerCase();
    for (final e in AppConstants.sports.entries) {
      if (e.value.toLowerCase() == lower) return e.key;
    }
    return text;
  }

  /// (min, max) to store on the event: one amount -> both equal; min only -> max 0 (= no limit). Used when saving events is built.
  // ignore: unused_element
  (int, int) get _participants {
    if (!_minMax) {
      final n = int.parse(_playersController.text.trim());
      return (n, n);
    }
    return (int.parse(_minParticipantsController.text.trim()), int.tryParse(_maxParticipantsController.text.trim()) ?? 0);
  }

  String? _validatePlayers(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return n != null && n >= 1 ? null : 'Podaj liczbę graczy (min. 1)';
  }

  String? _validateSport(String? v) {
    final t = (v ?? '').trim();
    return t.length >= 2 && t.length <= 30 ? null : 'Sport: 2-30 znaków';
  }

  String? _validateMin(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return n != null && n >= 1 ? null : 'Podaj liczbę graczy (min. 1)';
  }

  /// Optional: empty = no limit (stored as 0).
  String? _validateMax(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final max = int.tryParse(t);
    if (max == null || max < 1) return 'Podaj poprawną liczbę';
    final min = int.tryParse(_minParticipantsController.text.trim());
    return min != null && max < min ? 'Maksimum nie może być mniejsze niż minimum' : null;
  }

  String? _validatePrice(String? v) {
    final p = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
    return p != null && p >= 0 ? null : 'Podaj koszt (0 = bezpłatnie)';
  }

  Widget _recurrenceTile(String label, String type) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      value: _isRecurring && _recurrenceType == type,
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _isRecurring = value;
          _recurrenceType = value ? type : 'brak';
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const NavFab(),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96), // bottom room for the FAB menu
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Utwórz wydarzenie', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  VerificationBanner(onVerified: () => setState(() {})),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Tytuł wydarzenia'),
                    validator: (value) => value != null && value.trim().isEmpty ? 'Wymagany tytuł' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Opis'),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  Autocomplete<MapEntry<String, String>>(
                    displayStringForOption: (o) => o.value,
                    optionsBuilder: (text) {
                      final q = text.text.trim().toLowerCase();
                      if (q.isEmpty) return const Iterable.empty();
                      return AppConstants.sports.entries.where((e) => e.value.toLowerCase().contains(q));
                    },
                    onSelected: (o) => _sportText = o.value,
                    optionsViewBuilder: (context, onSelected, options) => Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 240, maxWidth: 320),
                          child: ListView(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            children: [
                              for (final o in options)
                                ListTile(
                                  dense: true,
                                  leading: SportIcon(o.key),
                                  title: Text(o.value),
                                  onTap: () => onSelected(o),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(
                        labelText: 'Sport',
                        helperText: 'Wybierz z podpowiedzi lub wpisz własny sport',
                      ),
                      onChanged: (v) => _sportText = v,
                      validator: _validateSport,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LocationPicker(onChanged: (l) => setState(() => _location = l)),
                  if (_location != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Wybrana lokalizacja: ${_location!.name}', style: Theme.of(context).textTheme.titleSmall),
                    ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text('Podaj minimum i maksimum graczy', style: Theme.of(context).textTheme.bodySmall),
                    value: _minMax,
                    onChanged: (v) => setState(() {
                      _minMax = v ?? false;
                      if (_minMax) {
                        _minParticipantsController.text = _playersController.text;
                      } else {
                        _playersController.text = _minParticipantsController.text;
                      }
                    }),
                  ),
                  if (!_minMax)
                    TextFormField(
                      controller: _playersController,
                      decoration: const InputDecoration(labelText: 'Liczba graczy'),
                      keyboardType: TextInputType.number,
                      validator: _validatePlayers,
                    )
                  else ...[
                    TextFormField(
                      controller: _minParticipantsController,
                      decoration: const InputDecoration(labelText: 'Minimalna liczba graczy'),
                      keyboardType: TextInputType.number,
                      validator: _validateMin,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _maxParticipantsController,
                      decoration: const InputDecoration(
                        labelText: 'Maksymalna liczba graczy (opcjonalnie)',
                        helperText: 'Puste = bez limitu',
                      ),
                      keyboardType: TextInputType.number,
                      validator: _validateMax,
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _priceController,
                    decoration: const InputDecoration(labelText: 'Całkowity koszt (PLN)'),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: _validatePrice,
                  ),
                  const SizedBox(height: 8),
                  _recurrenceTile('Cykliczne (cotygodniowe)', 'tygodniowe'),
                  _recurrenceTile('Cykliczne (comiesięczne)', 'comiesięczne'),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Utwórz wydarzenie'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
