import 'package:flutter/material.dart';

import '../../core/widgets/nav_fab.dart';

class EventCreateScreen extends StatefulWidget {
  const EventCreateScreen({super.key});

  @override
  State<EventCreateScreen> createState() => _EventCreateScreenState();
}

class _EventCreateScreenState extends State<EventCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _sportController;
  late TextEditingController _maxParticipantsController;
  late TextEditingController _priceController;
  bool _isRecurring = false;
  String _recurrenceType = 'tygodniowe';

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
    _sportController = TextEditingController();
    _maxParticipantsController = TextEditingController();
    _priceController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sportController.dispose();
    _maxParticipantsController.dispose();
    _priceController.dispose();
    super.dispose();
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
                const SizedBox(height: 24),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Tytuł wydarzenia'),
                  validator: (value) =>
                      value != null && value.trim().isEmpty
                          ? 'Wymagany tytuł'
                          : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Opis'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _sportController,
                  decoration: const InputDecoration(labelText: 'Sport'),
                  validator: (value) =>
                      value != null && value.trim().isEmpty
                          ? 'Wymany sport'
                          : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _maxParticipantsController,
                  decoration: const InputDecoration(labelText: 'Maksymalna liczba uczestników'),
                  keyboardType: TextInputType.number,
                  validator: (value) => value != null && int.tryParse(value) == null
                      ? 'Wymana prawidłowa liczba'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(labelText: 'Całkowity koszt (PLN)'),
                  keyboardType: TextInputType.number,
                  validator: (value) => value != null && double.tryParse(value) == null
                      ? 'Wymana prawidłowa cena'
                      : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        title: const Text('Cykliczne (cotygodniowe)'),
                        value: _isRecurring && _recurrenceType == 'tygodniowe',
                        onChanged: (value) {
                          setState(() {
                            if (value != null) {
                              _isRecurring = value;
                              _recurrenceType = value ? 'tygodniowe' : 'brak';
                            }
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: CheckboxListTile(
                        title: const Text('Cykliczne (comiesięczne)'),
                        value: _isRecurring && _recurrenceType == 'comiesięczne',
                        onChanged: (value) {
                          setState(() {
                            if (value != null) {
                              _isRecurring = value;
                              _recurrenceType = value ? 'comiesięczne' : 'brak';
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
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