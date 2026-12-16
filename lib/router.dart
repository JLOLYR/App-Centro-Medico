import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'screens/citas.dart';
import 'screens/cotizar.dart';
import 'screens/examenes.dart';
import 'screens/inicio.dart';
import 'screens/login.dart';
import 'screens/menu.dart';
import 'screens/notificaciones.dart';
import 'screens/recetas.dart';
import 'screens/reservar.dart';
import 'screens/shell.dart';

/// Notifica a GoRouter cuando cambia la sesión, para redirigir.
class _SesionListenable extends ChangeNotifier {
  _SesionListenable(Ref ref) {
    ref.listen(sesionProvider, (_, _) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _SesionListenable(ref);
  return GoRouter(
    initialLocation: '/inicio',
    refreshListenable: listenable,
    redirect: (context, state) {
      final conectado = ref.read(sesionProvider) != null;
      final enLogin = state.matchedLocation == '/login';
      if (state.matchedLocation == '/' || state.uri.path == '/') {
        return conectado ? '/inicio' : '/login';
      }
      if (!conectado && !enLogin) return '/login';
      if (conectado && enLogin) return '/inicio';
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/inicio'),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: '/notificaciones',
        builder: (_, _) => const NotificacionesScreen(),
      ),
      GoRoute(
        path: '/notificaciones/ajustes',
        builder: (_, _) => const AjustesNotificacionesScreen(),
      ),
      GoRoute(
        path: '/reservar',
        builder: (_, _) => const ReservarInicioScreen(),
        routes: [
          GoRoute(path: 'area', builder: (_, _) => const ReservarAreaScreen()),
          GoRoute(
            path: 'profesional',
            builder: (_, _) => const ReservarProfesionalScreen(),
          ),
          GoRoute(
            path: 'prestacion',
            builder: (_, _) => const ReservarPrestacionScreen(),
          ),
          GoRoute(path: 'hora', builder: (_, _) => const ReservarHoraScreen()),
          GoRoute(
            path: 'confirmar',
            builder: (_, _) => const ReservarConfirmarScreen(),
          ),
          GoRoute(
            path: 'exito',
            builder: (_, _) => const ReservarExitoScreen(),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ShellPrincipal(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inicio',
                builder: (_, _) => const InicioScreen(),
                routes: [
                  GoRoute(
                    path: 'preventiva',
                    builder: (_, _) => const SaludPreventivaScreen(),
                  ),
                  GoRoute(
                    path: 'examenes',
                    builder: (_, _) => const ExamenesScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (_, s) =>
                            InformeScreen(id: s.pathParameters['id']!),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'recetas',
                    builder: (_, _) => const RecetasScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (_, s) =>
                            RecetaScreen(id: s.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/citas',
                builder: (_, _) => const CitasScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, s) =>
                        DetalleCitaScreen(id: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cotizar',
                builder: (_, _) => const CotizarIntroScreen(),
                routes: [
                  GoRoute(
                    path: 'prevision',
                    builder: (_, _) => const CotizarPrevisionScreen(),
                  ),
                  GoRoute(
                    path: 'catalogo',
                    builder: (_, _) => const CotizarCatalogoScreen(),
                  ),
                  GoRoute(
                    path: 'resultado',
                    builder: (_, _) => const CotizarResultadoScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/menu',
                builder: (_, _) => const MenuScreen(),
                routes: [
                  GoRoute(
                    path: 'datos',
                    builder: (_, _) => const MisDatosScreen(),
                  ),
                  GoRoute(
                    path: 'familia',
                    builder: (_, _) => const MiFamiliaScreen(),
                  ),
                  GoRoute(
                    path: 'medicos',
                    builder: (_, _) => const MisMedicosScreen(),
                  ),
                  GoRoute(
                    path: 'descargas',
                    builder: (_, _) => const MisDescargasScreen(),
                  ),
                  GoRoute(
                    path: 'ayuda',
                    builder: (_, _) => const AyudaScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
