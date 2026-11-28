import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/theme.dart';

class HomeShell extends StatelessWidget {
  final Widget child;
  const HomeShell({super.key, required this.child});

  static const _paths = ['/home', '/rentals', '/quote', '/profile'];

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).uri.path;
    final idx = _paths.indexOf(loc).clamp(0, 3).toInt();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rentek'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Row(children: [
              Icon(Icons.location_on, size: 16, color: AppColors.amberDark),
              Text(' Mérida • <4h entrega', style: TextStyle(fontSize: 12)),
            ]),
          ),
        ],
      ),
      body: Column(children: [
        if (loc == '/home' || loc == '/quote')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.outline.withAlpha(70),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Expanded(child: _ModeButton(
                  label: 'Modo Guiado',
                  icon: Icons.auto_awesome,
                  selected: loc == '/home',
                  onTap: () => context.go('/home'),
                )),
                const SizedBox(width: 4),
                Expanded(child: _ModeButton(
                  label: 'Modo Experto',
                  icon: Icons.tune,
                  selected: loc == '/quote',
                  onTap: () => context.go('/quote'),
                )),
              ]),
            ),
          ),
        Expanded(child: child),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) => context.go(_paths[i]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.construction), label: 'Mis Rentas'),
          NavigationDestination(icon: Icon(Icons.calculate), label: 'Cotizador'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: selected ? AppColors.amber : AppColors.text),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.text,
                ),
              ),
            ),
          ]),
        ),
      );
}
