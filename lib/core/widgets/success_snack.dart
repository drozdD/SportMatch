import 'package:flutter/material.dart';

/// Green (tertiary) confirmation snackbar. Dark text on green keeps contrast above 4.5:1.
void showSuccessSnack(BuildContext context, String text) {
  final scheme = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: scheme.tertiary,
      content: Row(
        children: [
          Icon(Icons.check_circle, color: scheme.onTertiary),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(color: scheme.onTertiary))),
        ],
      ),
    ),
  );
}
