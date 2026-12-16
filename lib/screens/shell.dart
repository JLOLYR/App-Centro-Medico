import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme.dart';

/// Contenedor con la barra de navegación inferior: Inicio, Citas, Agendar, Cotizar, Menú.
class ShellPrincipal extends ConsumerWidget {
  const ShellPrincipal({super.key, required this.shell});
  final StatefulNavigationShell shell;

  // Índices de la barra (el 2 es «Agendar», que abre el flujo de reserva).
  static const _ramaPorIndice = {0: 0, 1: 1, 3: 2, 4: 3};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(sesionProvider);
    final indiceBarra = _ramaPorIndice.entries
        .firstWhere((e) => e.value == shell.currentIndex)
        .key;
    return Scaffold(
      body: shell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          currentIndex: indiceBarra,
          selectedItemColor: AppColors.primario,
          unselectedItemColor: const Color(0xFF616161),
          selectedFontSize: 14,
          unselectedFontSize: 14,
          iconSize: 30,
          onTap: (i) {
            if (i == 2) {
              context.push('/reservar');
              return;
            }
            final rama = _ramaPorIndice[i]!;
            shell.goBranch(rama, initialLocation: rama == shell.currentIndex);
          },
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Inicio',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Citas',
            ),
            const BottomNavigationBarItem(
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primario,
                child: Icon(Icons.add, color: Colors.white, size: 24),
              ),
              label: 'Agendar',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.monetization_on_outlined),
              activeIcon: Icon(Icons.monetization_on),
              label: 'Cotizar',
            ),
            BottomNavigationBarItem(
              icon: CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.acento,
                child: Text(
                  usuario?.inicial ?? '?',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
              label: 'Menú',
            ),
          ],
        ),
      ),
    );
  }
}
