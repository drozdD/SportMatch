import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../core/widgets/nav_fab.dart';
import '../../core/widgets/sport_icon.dart';
import '../../core/widgets/success_snack.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../repositories/event_repository.dart';
import '../../repositories/user_repository.dart';
import '../../utils/cost_utils.dart';

/// Event details; route argument = event id. Organizer sees management tools, everyone else the visitor view.
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final _events = EventRepository();
  final _users = UserRepository();
  final _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  String? _id;
  Stream<Event?>? _stream;
  Stream<AppUser?>? _me;
  Future<Map<String, AppUser>>? _people;
  String _peopleKey = '';
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id != null) return;
    _id = ModalRoute.of(context)!.settings.arguments as String;
    _stream = _events.watchEvent(_id!);
    _me = _users.watchUser(_uid);
  }

  /// Runs a write, shows errors, and a success text when given.
  Future<void> _run(Future<void> Function() action, {String? ok}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (ok != null && mounted) showSuccessSnack(context, ok);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Nie udało się: ${e is StateError ? e.message : e}')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');
  String _date(DateTime d) => '${_two(d.day)}.${_two(d.month)}.${d.year}';
  String _time(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

  Future<void> _edit(Event e) async {
    final title = TextEditingController(text: e.title);
    final desc = TextEditingController(text: e.description);
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edytuj wydarzenie'),
        content: Form(
          key: key,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: title,
              decoration: const InputDecoration(labelText: 'Tytuł'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Wymagany tytuł' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: desc,
              decoration: const InputDecoration(labelText: 'Opis'),
              maxLines: 4,
              validator: (v) => (v ?? '').trim().isEmpty ? 'Wymagany opis' : null,
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Anuluj')),
          FilledButton(onPressed: () => key.currentState!.validate() ? Navigator.pop(ctx, true) : null, child: const Text('Zapisz')),
        ],
      ),
    );
    if (ok == true) {
      await _run(() => _events.updateTexts(e.id, title: title.text.trim(), description: desc.text.trim()), ok: 'Zapisano zmiany');
    }
    title.dispose();
    desc.dispose();
  }

  Future<void> _delete(Event e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Usunąć wydarzenie?'),
        content: const Text('Tej operacji nie można cofnąć. Zapisani gracze stracą dostęp do wydarzenia.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Anuluj')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => _events.deleteEvent(e.id));
    if (mounted) Navigator.popUntil(context, (r) => r.settings.name == '/home' || r.isFirst);
  }

  /// Profiles of everyone listed on the event; refetched only when the id set changes.
  Future<Map<String, AppUser>> _profiles(Event e) {
    final ids = {e.organizerId, ...e.currentParticipants, ...e.pendingParticipants}.toList()..sort();
    final key = ids.join(',');
    if (key != _peopleKey) {
      _peopleKey = key;
      _people = _users.getUsers(ids);
    }
    return _people!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const NavFab(),
      body: SafeArea(
        child: StreamBuilder<Event?>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) return const Center(child: Text('Nie udało się wczytać wydarzenia'));
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            final e = snap.data;
            if (e == null) return const Center(child: Text('Wydarzenie nie istnieje'));
            return FutureBuilder<Map<String, AppUser>>(
              future: _profiles(e),
              builder: (context, people) => _body(e, people.data ?? const {}),
            );
          },
        ),
      ),
    );
  }

  Widget _body(Event e, Map<String, AppUser> people) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isOrganizer = e.organizerId == _uid;
    final players = e.maxParticipants > 0 ? '${e.participantCount} / ${e.maxParticipants}' : '${e.participantCount} (bez limitu)';
    final minText = e.minParticipants > 0 ? ', minimum ${e.minParticipants}' : '';
    final perPerson = CostUtils.calculatePerPerson(e.costSharing.totalCost, e.participantCount > 0 ? e.participantCount : 1);
    final organizerName = (people[e.organizerId]?.displayName.isNotEmpty ?? false) ? people[e.organizerId]!.displayName : e.organizerName;

    Widget row(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 20, color: scheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
          ]),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SportIcon(e.sport, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text(e.title, style: theme.textTheme.headlineSmall)),
          ]),
          const SizedBox(height: 4),
          Text(AppConstants.sportLabel(e.sport), style: theme.textTheme.titleSmall?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          row(Icons.event, '${_date(e.startTime)}, ${_time(e.startTime)} - ${_time(e.endTime)}'),
          row(Icons.place, e.venueName),
          if (e.level > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                for (var i = 1; i <= 3; i++) Icon(e.level >= i ? Icons.star : Icons.star_border, size: 20, color: scheme.primary),
                const SizedBox(width: 12),
                Text(Event.levelLabels[e.level], style: theme.textTheme.bodyLarge),
              ]),
            ),
          row(Icons.groups, 'Gracze: $players$minText'),
          row(
            Icons.payments,
            e.costSharing.totalCost == 0
                ? 'Bezpłatnie'
                : 'Koszt: ${CostUtils.formatPln(e.costSharing.totalCost)} (ok. ${CostUtils.formatPln(perPerson)} / os.)',
          ),
          if (e.isRecurring)
            row(
              Icons.repeat,
              e.recurrencePattern?.type == RecurrenceType.monthly ? 'Wydarzenie cykliczne (comiesięczne)' : 'Wydarzenie cykliczne (cotygodniowe)',
            ),
          row(Icons.person, 'Organizator: $organizerName'),
          const SizedBox(height: 8),
          Text(e.description, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 24),
          if (isOrganizer) ..._organizerTools(e, people) else _visitorActions(e),
          const SizedBox(height: 24),
          Text('Zapisani gracze', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final uid in e.currentParticipants)
            _personTile(
              people[uid],
              fallback: uid == e.organizerId ? e.organizerName : 'Gracz',
              subtitle: uid == e.organizerId ? 'Organizator' : null,
              trailing: isOrganizer && uid != e.organizerId
                  ? IconButton(
                      tooltip: 'Usuń gracza',
                      icon: const Icon(Icons.person_remove),
                      onPressed: _busy ? null : () => _run(() => _events.removePlayer(e.id, uid)),
                    )
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _personTile(AppUser? u, {required String fallback, String? subtitle, Widget? trailing}) {
    final name = (u?.displayName.isNotEmpty ?? false) ? u!.displayName : fallback;
    final photo = u?.photoURL ?? '';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundImage: photo.isNotEmpty ? CachedNetworkImageProvider(photo) : null,
        child: photo.isEmpty ? const Icon(Icons.person) : null,
      ),
      title: Text(name),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: trailing,
    );
  }

  Widget _visitorActions(Event e) {
    final joined = e.currentParticipants.contains(_uid);
    final pending = e.pendingParticipants.contains(_uid);
    final over = !e.endTime.isAfter(DateTime.now());
    final String label;
    final VoidCallback? action;
    if (joined) {
      label = 'Wypisz się';
      action = () => _run(() => _events.leave(e.id, _uid), ok: 'Wypisano z wydarzenia');
    } else if (pending) {
      label = 'Oczekuje na akceptację (anuluj)';
      action = () => _run(() => _events.cancelRequest(e.id, _uid), ok: 'Anulowano prośbę');
    } else if (over) {
      label = 'Wydarzenie już się zakończyło';
      action = null;
    } else if (e.isFull) {
      label = 'Brak wolnych miejsc';
      action = null;
    } else {
      label = 'Poproś o dołączenie';
      action = () => _run(() => _events.requestJoin(e.id, _uid), ok: 'Prośba wysłana do organizatora');
    }
    return StreamBuilder<AppUser?>(
      stream: _me,
      builder: (context, me) {
        final interested = me.data?.interestedEvents.contains(e.id) ?? false;
        return Row(children: [
          Expanded(child: ElevatedButton(onPressed: _busy ? null : action, child: Text(label))),
          const SizedBox(width: 8),
          IconButton(
            tooltip: interested ? 'Usuń z zainteresowanych' : 'Zainteresowany',
            isSelected: interested,
            icon: const Icon(Icons.bookmark_border),
            selectedIcon: const Icon(Icons.bookmark),
            onPressed: () => _run(() => _users.toggleInterested(_uid, e.id, on: !interested)),
          ),
        ]);
      },
    );
  }

  List<Widget> _organizerTools(Event e, Map<String, AppUser> people) {
    final theme = Theme.of(context);
    return [
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(onPressed: _busy ? null : () => _edit(e), icon: const Icon(Icons.edit), label: const Text('Edytuj')),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _busy ? null : () => _delete(e),
            icon: const Icon(Icons.delete),
            label: const Text('Usuń'),
            style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
          ),
        ),
      ]),
      if (e.pendingParticipants.isNotEmpty) ...[
        const SizedBox(height: 24),
        Text('Prośby o dołączenie (${e.pendingParticipants.length})', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final uid in e.pendingParticipants)
          _personTile(
            people[uid],
            fallback: 'Gracz',
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: 'Odrzuć',
                icon: const Icon(Icons.close),
                onPressed: _busy ? null : () => _run(() => _events.reject(e.id, uid)),
              ),
              IconButton(
                tooltip: 'Zaakceptuj',
                icon: Icon(Icons.check, color: theme.colorScheme.tertiary),
                onPressed: _busy ? null : () => _run(() => _events.accept(e.id, uid), ok: 'Gracz zaakceptowany'),
              ),
            ]),
          ),
      ],
    ];
  }
}
