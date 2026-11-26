import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';

/// Dropdown of predefined sports + free-text "own sport"; picked sports show as removable chips.
/// Values are predefined ids or the user's own text (see AppConstants.sportLabel).
class SportsPicker extends StatefulWidget {
  final List<String> value;
  final ValueChanged<List<String>> onChanged;

  const SportsPicker({super.key, required this.value, required this.onChanged});

  @override
  State<SportsPicker> createState() => _SportsPickerState();
}

class _SportsPickerState extends State<SportsPicker> {
  final _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _addCustom() {
    final text = _customController.text.trim();
    if (text.length < 2 || text.length > 30) {
      _snack('Nazwa sportu: 2-30 znaków');
      return;
    }
    final lower = text.toLowerCase();
    final taken = widget.value.any((s) => AppConstants.sportLabel(s).toLowerCase() == lower) ||
        AppConstants.sports.values.any((l) => l.toLowerCase() == lower);
    if (taken) {
      _snack('Ten sport jest już na liście');
      return;
    }
    widget.onChanged([...widget.value, text]);
    _customController.clear();
  }

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final available = AppConstants.sports.entries.where((e) => !widget.value.contains(e.key)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputDecorator(
          decoration: const InputDecoration(labelText: 'Wybierz sport z listy'),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: null, // always reset: the picked sport moves to the chips below
              isDense: true,
              isExpanded: true,
              items: [for (final e in available) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) => widget.onChanged([...widget.value, v!]),
            ),
          ),
        ),
        if (widget.value.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final s in widget.value)
                InputChip(
                  label: Text(AppConstants.sportLabel(s)),
                  onDeleted: () => widget.onChanged(widget.value.where((x) => x != s).toList()),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customController,
                decoration: const InputDecoration(labelText: 'Dodaj własny sport'),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addCustom(),
              ),
            ),
            IconButton(tooltip: 'Dodaj sport', onPressed: _addCustom, icon: const Icon(Icons.add)),
          ],
        ),
      ],
    );
  }
}
