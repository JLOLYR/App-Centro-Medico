import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/demo_data.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/comunes.dart';
import 'reservar.dart';

const String versionApp = '0.1.0 (prototipo)';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(sesionProvider);
    Widget item(IconData i, String t, String ruta, {bool push = false}) =>
        Column(
          children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 4,
              ),
              leading: Icon(i, color: AppColors.primario, size: 28),
              title: Text(t, style: const TextStyle(fontSize: 17)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => push ? context.push(ruta) : context.go(ruta),
            ),
            const Divider(indent: 20, endIndent: 20),
          ],
        );

    return Scaffold(
      appBar: barraSuperior(context, mostrarAtras: false),
      body: ListView(
        children: [
          if (usuario != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                children: [
                  AvatarIniciales(
                    usuario.inicial,
                    radio: 28,
                    color: AppColors.acento,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          usuario.nombre,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'RUT ${usuario.rut}',
                          style: const TextStyle(
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const _Seccion('Cuenta'),
          item(Icons.person_outline, 'Mis datos', '/menu/datos'),
          item(Icons.family_restroom_outlined, 'Mi familia', '/menu/familia'),
          item(Icons.favorite_border, 'Mis profesionales', '/menu/medicos'),
          item(
            Icons.description_outlined,
            'Mis exámenes e informes',
            '/inicio/examenes',
          ),
          item(Icons.medication_outlined, 'Mis recetas', '/inicio/recetas'),
          item(
            Icons.notifications_none,
            'Notificaciones',
            '/notificaciones',
            push: true,
          ),
          item(Icons.download_outlined, 'Mis descargas', '/menu/descargas'),
          const _Seccion('Soporte'),
          item(Icons.help_outline, 'Ayuda y contacto', '/menu/ayuda'),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 260,
              child: FilledButton.icon(
                onPressed: () => ejecutar(
                  context,
                  () => ref.read(sesionProvider.notifier).cerrar(),
                ),
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Versión App $versionApp',
              style: TextStyle(color: AppColors.textoSecundario),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
    child: Text(
      texto,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
    ),
  );
}

class MisDatosScreen extends ConsumerStatefulWidget {
  const MisDatosScreen({super.key});

  @override
  ConsumerState<MisDatosScreen> createState() => _MisDatosScreenState();
}

class _MisDatosScreenState extends ConsumerState<MisDatosScreen> {
  late final TextEditingController _correo;
  late final TextEditingController _telefono;
  String? _prevision;

  @override
  void initState() {
    super.initState();
    final u = ref.read(sesionProvider)!;
    _correo = TextEditingController(text: u.correo);
    _telefono = TextEditingController(text: u.telefono);
    _prevision = u.prevision;
  }

  @override
  void dispose() {
    _correo.dispose();
    _telefono.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(sesionProvider)!;
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          const TituloPantalla('Mis datos'),
          TextField(
            enabled: false,
            controller: TextEditingController(text: u.nombre),
            decoration: const InputDecoration(labelText: 'Nombre completo'),
          ),
          const SizedBox(height: 14),
          TextField(
            enabled: false,
            controller: TextEditingController(text: u.rut),
            decoration: const InputDecoration(labelText: 'RUT'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _correo,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _telefono,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Teléfono'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _prevision,
            decoration: const InputDecoration(labelText: 'Previsión'),
            items: [
              for (final p in ['Fonasa', ...isapres, 'Particular'])
                DropdownMenuItem(value: p, child: Text(p)),
            ],
            onChanged: (v) => setState(() => _prevision = v),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => ejecutar(
              context,
              () => ref
                  .read(sesionProvider.notifier)
                  .actualizar(
                    u.copyWith(
                      correo: _correo.text,
                      telefono: _telefono.text,
                      prevision: _prevision,
                    ),
                  ),
              exito: 'Sus datos fueron actualizados.',
            ),
            child: const Text('Guardar cambios'),
          ),
        ],
      ),
    );
  }
}

class MiFamiliaScreen extends ConsumerWidget {
  const MiFamiliaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familia = ref.watch(familiaProvider);
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const TituloPantalla(
            'Mi familia',
            subtitulo:
                'Agende y revise las citas de sus familiares desde su cuenta.',
          ),
          for (final p in familia)
            OpcionTarjeta(
              titulo: p.nombre,
              subtitulo: '${p.parentesco} · RUT ${p.rut}',
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'agendar') {
                    ref.read(reservaProvider.notifier).reiniciar(p.id);
                    context.push('/reservar/area');
                  } else {
                    ejecutar(
                      context,
                      () => ref.read(familiaProvider.notifier).eliminar(p.id),
                      exito:
                          '${p.primerNombre} fue eliminado(a) de su grupo familiar.',
                    );
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'agendar',
                    child: Text('Agendar para este familiar'),
                  ),
                  PopupMenuItem(value: 'eliminar', child: Text('Eliminar')),
                ],
              ),
            ),
          if (familia.isEmpty)
            const EstadoVacio(
              titulo: 'Sin familiares',
              mensaje:
                  'Agregue a sus cargas o familiares para gestionar sus citas.',
            ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton.icon(
              onPressed: () => _agregar(context, ref),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Agregar familiar'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _agregar(BuildContext context, WidgetRef ref) async {
    final nombre = TextEditingController();
    final rut = TextEditingController();
    var parentesco = 'Hijo(a)';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: const Text('Agregar familiar'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombre,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rut,
                decoration: const InputDecoration(labelText: 'RUT'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: parentesco,
                decoration: const InputDecoration(labelText: 'Parentesco'),
                items: [
                  for (final p in [
                    'Hijo(a)',
                    'Cónyuge',
                    'Padre',
                    'Madre',
                    'Otro',
                  ])
                    DropdownMenuItem(value: p, child: Text(p)),
                ],
                onChanged: (v) => setState(() => parentesco = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && nombre.text.trim().isNotEmpty && context.mounted) {
      await ejecutar(
        context,
        () => ref
            .read(familiaProvider.notifier)
            .agregar(rut.text.trim(), nombre.text.trim(), parentesco),
        exito: 'Familiar agregado.',
      );
    }
  }
}

class MisMedicosScreen extends ConsumerWidget {
  const MisMedicosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritos = ref.watch(favoritosProvider);
    final porArea = <Area, List<Profesional>>{};
    for (final p in profesionales) {
      porArea.putIfAbsent(p.areas.first, () => []).add(p);
    }
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla(
            'Mis profesionales',
            subtitulo:
                'Marque sus favoritos para encontrarlos primero al agendar.',
          ),
          for (final e in porArea.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Text(
                e.key.nombre,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primario,
                ),
              ),
            ),
            for (final p in e.value)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading: ImagenOIcono(
                  ruta: p.foto,
                  icono: Icons.person_outline,
                  ancho: 48,
                  alto: 48,
                  radio: 24,
                ),
                title: Text(p.nombre),
                subtitle: Text(p.especialidad),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Agendar',
                      icon: const Icon(
                        Icons.event_available_outlined,
                        color: AppColors.primario,
                      ),
                      onPressed: () {
                        ref.read(reservaProvider.notifier).profesionalFijo(p);
                        context.push('/reservar/prestacion');
                      },
                    ),
                    IconButton(
                      tooltip: favoritos.contains(p.id)
                          ? 'Quitar de favoritos'
                          : 'Agregar a favoritos',
                      icon: Icon(
                        favoritos.contains(p.id)
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: favoritos.contains(p.id)
                            ? AppColors.error
                            : AppColors.textoSecundario,
                      ),
                      onPressed: () =>
                          ref.read(favoritosProvider.notifier).alternar(p.id),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class MisDescargasScreen extends ConsumerWidget {
  const MisDescargasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final descargas = ref.watch(descargasProvider);
    return Scaffold(
      appBar: barraSuperior(context),
      body: descargas.isEmpty
          ? EstadoVacio(
              titulo: 'Sin descargas',
              mensaje: 'Los informes que descargue aparecerán aquí.',
              icono: Icons.download_outlined,
              accion: SizedBox(
                width: 240,
                child: FilledButton(
                  onPressed: () => context.go('/inicio/examenes'),
                  child: const Text('Ver mis exámenes'),
                ),
              ),
            )
          : ListView(
              children: [
                const TituloPantalla('Mis descargas'),
                for (final d in descargas)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    leading: const Icon(
                      Icons.picture_as_pdf,
                      color: AppColors.error,
                      size: 32,
                    ),
                    title: Text(d),
                    trailing: IconButton(
                      icon: const Icon(Icons.share_outlined),
                      onPressed: () => mostrarAviso(
                        context,
                        'Prototipo: se abriría el menú para compartir el archivo.',
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class AyudaScreen extends StatelessWidget {
  const AyudaScreen({super.key});

  static const _preguntas = [
    (
      '¿Cómo puedo agendar una hora?',
      'Desde esta app, en «Agendar». También puede hacerlo por WhatsApp o llamando al $telefonoCentro.',
    ),
    (
      '¿Aceptan Fonasa o Isapre?',
      'La mayoría de nuestros profesionales atienden de manera particular, con precios accesibles. Medicina general y fonoaudiología aceptan Fonasa e Isapre; es recomendable consultar previamente.',
    ),
    (
      '¿Cuáles son los horarios de atención?',
      'De lunes a viernes, de 10:00 a 18:00 hrs. No se atiende sábados ni domingos. Por WhatsApp o llamadas atendemos de 08:30 a 19:30 hrs.',
    ),
    (
      '¿Qué medios de pago aceptan?',
      'Efectivo, transferencia bancaria y tarjetas de débito o crédito.',
    ),
    (
      '¿Cuándo estará listo el informe de mi ecografía?',
      'El médico radiólogo informa su examen y le avisaremos con una notificación cuando pueda descargarlo en «Mis exámenes».',
    ),
    (
      '¿Necesito orden médica para una ecografía?',
      'Sí, las ecografías requieren orden médica. Puede fotografiarla al momento de agendar.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla('Ayuda y contacto'),
          for (final (p, r) in _preguntas)
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20),
              childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              title: Text(
                p,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              children: [
                Text(
                  r,
                  style: const TextStyle(
                    color: AppColors.textoSecundario,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Contáctenos',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: const Icon(
              Icons.phone_outlined,
              color: AppColors.primario,
            ),
            title: const Text(telefonoCentro),
            subtitle: const Text(horarioContacto),
            onTap: () =>
                mostrarAviso(context, 'Prototipo: se iniciaría la llamada.'),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: const Icon(Icons.chat_outlined, color: AppColors.primario),
            title: const Text('Escríbanos por WhatsApp'),
            onTap: () =>
                mostrarAviso(context, 'Prototipo: se abriría WhatsApp.'),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: const Icon(
              Icons.place_outlined,
              color: AppColors.primario,
            ),
            title: const Text(direccionCentro),
            subtitle: const Text('$referenciaCentro\n$horarioAtencion'),
            isThreeLine: true,
            onTap: () =>
                mostrarAviso(context, 'Prototipo: se abriría el mapa.'),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: const Icon(
              Icons.camera_alt_outlined,
              color: AppColors.primario,
            ),
            title: const Text('Instagram $instagramCentro'),
            onTap: () =>
                mostrarAviso(context, 'Prototipo: se abriría Instagram.'),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            leading: const Icon(
              Icons.privacy_tip_outlined,
              color: AppColors.primario,
            ),
            title: const Text('Política de privacidad'),
            onTap: () => mostrarAviso(
              context,
              'Prototipo: se abriría la política de privacidad.',
            ),
          ),
        ],
      ),
    );
  }
}
