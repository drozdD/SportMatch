import 'package:flutter/material.dart';

class NavFabItem {
  final IconData icon;
  final String label;
  final String route;
  const NavFabItem(this.icon, this.label, this.route);
}

/// The app's only navigation: a FAB that expands into a column of icon-only buttons.
/// Add new destinations to [navFabItems]; screens just use `floatingActionButton: const NavFab()`.
const navFabItems = [
  NavFabItem(Icons.person, 'Mój profil', '/profile'),
  NavFabItem(Icons.place, 'Miejsca', '/venues'),
  NavFabItem(Icons.add_circle, 'Utwórz wydarzenie', '/event/create'),
];

class NavFab extends StatefulWidget {
  const NavFab({super.key});

  @override
  State<NavFab> createState() => _NavFabState();
}

class _NavFabState extends State<NavFab> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
    reverseDuration: const Duration(milliseconds: 180), // closing is faster than opening
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    _controller.duration = MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 250);
    _controller.isDismissed ? _controller.forward() : _controller.reverse();
  }

  Future<void> _go(VoidCallback navigate) async {
    await _controller.reverse();
    if (mounted) navigate();
  }

  @override
  Widget build(BuildContext context) {
    final current = ModalRoute.of(context)?.settings.name;
    final entries = <(IconData, String, VoidCallback)>[
      for (final item in navFabItems.reversed)
        if (item.route != current)
          (item.icon, item.label, () => Navigator.pushNamed(context, item.route)),
      if (Navigator.canPop(context)) (Icons.arrow_back, 'Wstecz', () => Navigator.pop(context)),
    ];
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return PopScope(
          canPop: _controller.isDismissed,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _controller.reverse(); // first back press only closes the menu
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                _item(entries[i], i, entries.length, scheme),
                SizedBox(height: 16 * _controller.value),
              ],
              Semantics(
                label: _controller.isDismissed ? 'Otwórz menu' : 'Zamknij menu',
                child: FloatingActionButton(
                  heroTag: null,
                  tooltip: _controller.isDismissed ? 'Menu' : 'Zamknij',
                  onPressed: _toggle,
                  child: AnimatedIcon(icon: AnimatedIcons.menu_close, progress: _controller),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _item((IconData, String, VoidCallback) e, int index, int count, ColorScheme scheme) {
    // Items nearest the main button appear first (small stagger).
    final fromMain = count - 1 - index;
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(0.1 * fromMain, 0.6 + 0.1 * fromMain, curve: Curves.easeOutCubic),
    );
    return ClipRect(
      child: Align(
        alignment: Alignment.bottomRight,
        heightFactor: curve.value,
        child: Opacity(
          opacity: curve.value,
          child: Transform.scale(
            scale: 0.6 + 0.4 * curve.value,
            alignment: Alignment.bottomRight,
            child: Semantics(
              label: e.$2,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: e.$2,
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                // small FAB is 40dp; extra padding keeps a 48dp tap target
                materialTapTargetSize: MaterialTapTargetSize.padded,
                onPressed: _controller.isCompleted ? () => _go(e.$3) : null,
                child: Icon(e.$1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
