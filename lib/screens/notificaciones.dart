import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/comunes.dart';

class NotificacionesScreen extends ConsumerStatefulWidget {
  const NotificacionesScreen({super.key});

  @override
  ConsumerState<NotificacionesScreen> createState() =>
      _NotificacionesScreenState();
}

class _NotificacionesScreenState extends ConsumerState<NotificacionesScreen> {
  @override
  void dispose() {
    // Al salir, todas quedan como leídas.
    ref.read(notificacionesProvider.notifier).marcarTodasLeidas();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lista = ref.watch(notificacionesProvider);
    return Scaffold(
      appBar: barraSuperior(
        context,
        acciones: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Ajustes',
            onPressed: () => context.push('/notificaciones/ajustes'),
          ),
        ],
      ),
      body: lista.isEmpty
          ? const EstadoVacio(
              titulo: 'Sin notificaciones',
              mensaje: 'Aquí verá sus avisos y recordatorios.',
              icono: Icons.notifications_none,
            )
          : ListView(
              children: [
                const TituloPantalla('Notificaciones'),
                for (final n in lista)
                  Container(
                    color: n.leida ? Colors.white : AppColors.fondoTarjeta,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primarioClaro,
                          child: Icon(
                            Icons.mail_outline,
                            color: AppColors.primario,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.titulo,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                n.mensaje,
                                style: const TextStyle(fontSize: 15),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                fechaCorta(n.fecha),
                                style: const TextStyle(
                                  color: AppColors.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!n.leida)
                          const CircleAvatar(
                            radius: 5,
                            backgroundColor: AppColors.error,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class AjustesNotificacionesScreen extends ConsumerWidget {
  const AjustesNotificacionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(ajustesProvider);
    final n = ref.read(ajustesProvider.notifier);
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const TituloPantalla('Ajustes de notificaciones'),
          SwitchListTile(
            title: const Text('Recordatorios de citas'),
            subtitle: const Text('El día anterior y 2 horas antes'),
            value: a.recordatorios,
            onChanged: (v) => n.set(recordatorios: v),
          ),
          SwitchListTile(
            title: const Text('Llamado a sala o box'),
            subtitle: const Text('Cuando sea su turno de atención'),
            value: a.llamadoBox,
            onChanged: (v) => n.set(llamadoBox: v),
          ),
          SwitchListTile(
            title: const Text('Informes disponibles'),
            subtitle: const Text('Cuando su informe esté listo para descargar'),
            value: a.informes,
            onChanged: (v) => n.set(informes: v),
          ),
          SwitchListTile(
            title: const Text('Novedades y campañas'),
            subtitle: const Text('Promociones y campañas preventivas'),
            value: a.novedades,
            onChanged: (v) => n.set(novedades: v),
          ),
        ],
      ),
    );
  }
}
