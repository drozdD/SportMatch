import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import 'sport_icon.dart';

/// Type-ahead sport field: suggestions from the predefined list (with icons) as you type, or add your own text.
/// Picked sports show as removable chips. Values are predefined ids or the user's own text (see AppConstants.sportLabel).
class SportsPicker extends StatefulWidget {
  final List<String> value;
  final ValueChanged<List<String>> onChanged;

  const SportsPicker({super.key, required this.value, required this.onChanged});

  @override
  State<SportsPicker> createState() => _SportsPickerState();
}

class _SportsPickerState extends State<SportsPicker> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _snack(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Adds the typed text: a predefined sport when it matches a label exactly, otherwise a custom one.
  void _add([String? picked]) {
    final text = (picked ?? _controller.text).trim();
    if (text.length < 2 || text.length > 30) return _snack('Nazwa sportu: 2-30 znaków');
    final lower = text.toLowerCase();
    final id = AppConstants.sports.entries.where((e) => e.value.toLowerCase() == lower).map((e) => e.key).firstOrNull;
    final value = id ?? text;
    if (widget.value.any((s) => AppConstants.sportLabel(s).toLowerCase() == lower)) return _snack('Ten sport jest już dodany');
    widget.onChanged([...widget.value, value]);
    _controller.clear();
    _focus.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: RawAutocomplete<MapEntry<String, String>>(
                textEditingController: _controller,
                focusNode: _focus,
                displayStringForOption: (o) => o.value,
                optionsBuilder: (text) {
                  final q = text.text.trim().toLowerCase();
                  if (q.isEmpty) return const Iterable.empty();
                  return AppConstants.sports.entries
                      .where((e) => !widget.value.contains(e.key) && e.value.toLowerCase().contains(q));
                },
                onSelected: (o) => _add(o.value),
                fieldViewBuilder: (context, controller, focusNode, onSubmitted) => TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(labelText: 'Dodaj sport'),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _add(),
                ),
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
              ),
            ),
            IconButton(tooltip: 'Dodaj sport', onPressed: _add, icon: const Icon(Icons.add)),
          ],
        ),
        // Outside the Row: a helper text inside the field made the + button centre on field + text.
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 16),
          child: Text(
            'Zacznij pisać, aby zobaczyć podpowiedzi, lub wpisz własny sport',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        if (widget.value.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final s in widget.value)
                InputChip(
                  avatar: SportIcon(s, size: 18),
                  label: Text(AppConstants.sportLabel(s)),
                  onDeleted: () => widget.onChanged(widget.value.where((x) => x != s).toList()),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
