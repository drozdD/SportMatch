import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../models/venue_model.dart';

void showVenueSheet(BuildContext context, Venue venue) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(venue.name, style: text.headlineSmall),
              const SizedBox(height: 4),
              Text(venue.address),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text(venue.type.label)),
                  for (final s in venue.sport) Chip(label: Text(AppConstants.sportLabel(s))),
                ],
              ),
              const SizedBox(height: 12),
              Text(venue.pricePerHour > 0 ? '${venue.pricePerHour.toStringAsFixed(0)} zł / godz.' : 'Bezpłatne'),
              if (venue.contactPhone.isNotEmpty) Text('Tel.: ${venue.contactPhone}'),
            ],
          ),
        ),
      );
    },
  );
}
