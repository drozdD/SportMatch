import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../core/widgets/sport_icon.dart';
import '../../core/widgets/verification_banner.dart';
import '../../models/event_model.dart';
import '../../repositories/event_repository.dart';
import '../../repositories/user_repository.dart';
import '../../utils/cost_utils.dart';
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
  final _dateController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  bool _minMax = false; // false: one amount of players; true: separate min / optional max
  int _level = 0; // optional advancement: 0 = not set, 1-3 stars
  bool _locationError = false;
  bool _saving = false;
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
    _dateController.dispose();
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');
  String _fmtTime(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}';

  /// Event start / end as full DateTimes (end is the same day). Used when saving events is built.
  (DateTime, DateTime) get _times => (
        DateTime(_date!.year, _date!.month, _date!.day, _start!.hour, _start!.minute),
        DateTime(_date!.year, _date!.month, _date!.day, _end!.hour, _end!.minute),
      );

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d == null) return;
    setState(() {
      _date = d;
      _dateController.text = '${_two(d.day)}.${_two(d.month)}.${d.year}';
    });
  }

  Future<void> _pickTime({required bool start}) async {
    final init = (start ? _start : _end) ?? _start ?? TimeOfDay.now();
    final t = await showTimePicker(
      context: context,
      initialTime: init,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null) return;
    setState(() {
      if (start) {
        _start = t;
        _startController.text = _fmtTime(t);
        // default end = start + 1 h (same day), only when end is not set yet
        if (_end == null && t.hour < 23) {
          _end = TimeOfDay(hour: t.hour + 1, minute: t.minute);
          _endController.text = _fmtTime(_end!);
        }
      } else {
        _end = t;
        _endController.text = _fmtTime(t);
      }
    });
  }

  String? _validateDate(String? v) {
    if (_date == null) return 'Wybierz datę';
    if (_start != null) {
      final s = DateTime(_date!.year, _date!.month, _date!.day, _start!.hour, _start!.minute);
      if (!s.isAfter(DateTime.now())) return 'Wydarzenie musi być w przyszłości';
    }
    return null;
  }

  String? _validateEnd(String? v) {
    if (_end == null) return 'Wybierz godzinę zakończenia';
    if (_start != null && _end!.hour * 60 + _end!.minute <= _start!.hour * 60 + _start!.minute) {
      return 'Koniec musi być po początku';
    }
    return null;
  }

  Widget _pickerField(TextEditingController c, String label, IconData icon, VoidCallback onTap, String? Function(String?) validator) {
    return TextFormField(
      controller: c,
      readOnly: true,
      onTap: onTap,
      decoration: InputDecoration(labelText: label, suffixIcon: Icon(icon)),
      validator: validator,
    );
  }

  /// Stored sport: the predefined id when the text equals a known label, otherwise the custom text
  /// (same convention as users.sports / AppConstants.sportLabel). Used when saving events is built.
  String get _sportValue {
    final text = _sportText.trim();
    final lower = text.toLowerCase();
    for (final e in AppConstants.sports.entries) {
      if (e.value.toLowerCase() == lower) return e.key;
    }
    return text;
  }

  /// (min, max) to store on the event: one amount -> both equal; min only -> max 0 (= no limit). Used when saving events is built.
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

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _submit() async {
    final formOk = _formKey.currentState!.validate();
    final locOk = _location != null;
    setState(() => _locationError = !locOk);
    if (!formOk || !locOk) {
      _snack('Uzupełnij wymagane pola (tytuł, opis, sport, lokalizacja, termin, liczba graczy)');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      // Re-check: the user may have clicked the verification link since the last launch (rules require it).
      if (!await UserRepository().syncVerified()) {
        _snack('Potwierdź adres email, aby tworzyć wydarzenia');
        return;
      }
      final me = await UserRepository().getUsers([user.uid]);
      final (start, end) = _times;
      final (min, max) = _participants;
      final total = double.parse(_priceController.text.trim().replaceAll(',', '.'));
      final now = DateTime.now();
      final loc = _location!;
      final id = await EventRepository().createEvent(Event(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        sport: _sportValue,
        organizerId: user.uid,
        organizerName: me[user.uid]?.displayName ?? user.displayName ?? '',
        organizerPhoto: me[user.uid]?.photoURL,
        venueId: loc.venueId,
        venueName: loc.name,
        venueLocation: loc.point,
        startTime: start,
        endTime: end,
        minParticipants: min,
        level: _level,
        maxParticipants: max,
        currentParticipants: [user.uid], // organizer is player #1
        participantCount: 1,
        costSharing: CostSharing(
          totalCost: total,
          perPerson: CostUtils.calculatePerPerson(total, max > 0 ? max : min),
          paidBy: {},
          status: CostStatus.unpaid,
        ),
        isRecurring: _isRecurring,
        // shortcut: only the pattern is stored, repeated instances are not generated yet
        recurrencePattern: _isRecurring
            ? RecurrencePattern(
                type: _recurrenceType == 'comiesięczne' ? RecurrenceType.monthly : RecurrenceType.weekly,
                daysOfWeek: [start.weekday % 7],
              )
            : null,
        status: EventStatus.active,
        createdAt: now,
        updatedAt: now,
      ));
      if (mounted) Navigator.pushReplacementNamed(context, '/event', arguments: id);
    } catch (e) {
      _snack('Nie udało się utworzyć wydarzenia: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Optional advancement: tapping star n fills stars 1..n; tapping the current last star clears it.
  Widget _levelPicker() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Zaawansowanie (opcjonalnie)', style: theme.textTheme.bodyMedium),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 3; i++)
              IconButton(
                tooltip: Event.levelLabels[i],
                icon: Icon(_level >= i ? Icons.star : Icons.star_border, color: theme.colorScheme.primary, size: 32),
                onPressed: () => setState(() => _level = _level == i ? 0 : i),
              ),
          ],
        ),
        Center(child: Text(_level == 0 ? 'Bez określenia' : Event.levelLabels[_level], style: theme.textTheme.bodySmall)),
      ],
    );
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
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Wymagany opis' : null,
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
                  _levelPicker(),
                  const SizedBox(height: 16),
                  LocationPicker(onChanged: (l) => setState(() {
                    _location = l;
                    if (l != null) _locationError = false;
                  })),
                  if (_locationError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Wybierz lokalizację wydarzenia', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ),
                  if (_location != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Wybrana lokalizacja: ${_location!.name}', style: Theme.of(context).textTheme.titleSmall),
                    ),
                  const SizedBox(height: 16),
                  _pickerField(_dateController, 'Data', Icons.calendar_today, _pickDate, _validateDate),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _pickerField(_startController, 'Początek', Icons.schedule, () => _pickTime(start: true), (_) => _start == null ? 'Wybierz godzinę' : null)),
                      const SizedBox(width: 16),
                      Expanded(child: _pickerField(_endController, 'Koniec', Icons.schedule, () => _pickTime(start: false), _validateEnd)),
                    ],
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
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Utwórz wydarzenie'),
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
