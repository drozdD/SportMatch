import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../models/venue_model.dart';
import '../../repositories/venue_repository.dart';
import 'venue_sheet.dart';

class VenuesListScreen extends StatelessWidget {
  const VenuesListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const NavFab(),
      body: SafeArea(
        child: StreamBuilder<List<Venue>>(
          stream: VenueRepository().watchVenues(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Błąd ładowania miejsc: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final venues = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
              children: [
                Text('Miejsca', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/venue/add'),
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Dodaj miejsce'),
                ),
                const SizedBox(height: 16),
                if (venues.isEmpty) const Text('Brak miejsc'),
                for (final v in venues)
                  Card(
                    child: ListTile(
                      onTap: () => showVenueSheet(context, v),
                      title: Text(v.name),
                      subtitle: Text(
                        '${v.address}\n${v.sport.map(AppConstants.sportLabel).join(', ')}',
                      ),
                      isThreeLine: true,
                      trailing: Text(v.pricePerHour > 0 ? '${v.pricePerHour.toStringAsFixed(0)} zł' : 'Free'),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
