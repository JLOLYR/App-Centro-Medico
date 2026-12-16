import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/backend.dart';
import '../data/demo_data.dart';
import '../data/models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/comunes.dart';

/// Estado del flujo de reserva, paso a paso.
class Reserva {
  const Reserva({
    this.pacienteId,
    this.area,
    this.profesional,
    this.profesionalFijo = false,
    this.prestacion,
    this.fecha,
    this.modalidad = Modalidad.presencial,
    this.ordenAdjunta = false,
    this.archivoOrden,
  });

  final String? pacienteId;
  final Area? area;
  final Profesional? profesional;
  final bool profesionalFijo;
  final Prestacion? prestacion;
  final DateTime? fecha;
  final Modalidad modalidad;
  final bool ordenAdjunta;

  /// Archivo real de la orden (solo con servidor; en demo basta la marca).
  final Adjunto? archivoOrden;

  Reserva copyWith({
    String? pacienteId,
    Area? area,
    Profesional? profesional,
    bool limpiarProfesional = false,
    bool? profesionalFijo,
    Prestacion? prestacion,
    DateTime? fecha,
    bool limpiarFecha = false,
    Modalidad? modalidad,
    bool? ordenAdjunta,
    Adjunto? archivoOrden,
    bool limpiarOrden = false,
  }) => Reserva(
    pacienteId: pacienteId ?? this.pacienteId,
    area: area ?? this.area,
    profesional: limpiarProfesional ? null : (profesional ?? this.profesional),
    profesionalFijo: profesionalFijo ?? this.profesionalFijo,
    prestacion: prestacion ?? this.prestacion,
    fecha: limpiarFecha ? null : (fecha ?? this.fecha),
    modalidad: modalidad ?? this.modalidad,
    ordenAdjunta: ordenAdjunta ?? this.ordenAdjunta,
    archivoOrden: limpiarOrden ? null : (archivoOrden ?? this.archivoOrden),
  );
}

class ReservaNotifier extends Notifier<Reserva> {
  @override
  Reserva build() => const Reserva();

  void reiniciar(String pacienteId) => state = Reserva(pacienteId: pacienteId);
  void paciente(String id) => state = state.copyWith(pacienteId: id);
  void area(Area a) => state = Reserva(pacienteId: state.pacienteId, area: a);
  void profesionalFijo(Profesional p) => state = Reserva(
    pacienteId: state.pacienteId,
    area: p.areas.first,
    profesional: p,
    profesionalFijo: true,
  );
  void prestacion(Prestacion p) => state = state.copyWith(
    prestacion: p,
    limpiarFecha: true,
    modalidad: Modalidad.presencial,
    ordenAdjunta: false,
    limpiarOrden: true,
    limpiarProfesional: !state.profesionalFijo,
  );
  void profesional(Profesional p) =>
      state = state.copyWith(profesional: p, limpiarFecha: true);
  void fecha(DateTime f) => state = state.copyWith(fecha: f);
  void modalidad(Modalidad m) => state = state.copyWith(modalidad: m);
  void orden(bool v, [Adjunto? archivo]) => state = v
      ? state.copyWith(ordenAdjunta: true, archivoOrden: archivo)
      : state.copyWith(ordenAdjunta: false, limpiarOrden: true);

  void iniciarConPrestacion(Prestacion p, String pacienteId) =>
      state = Reserva(pacienteId: pacienteId, area: p.area, prestacion: p);
}

final reservaProvider = NotifierProvider<ReservaNotifier, Reserva>(
  ReservaNotifier.new,
);

// ---------------------------------------------------------------------------
// Paso 1: para quién y cómo buscar

class ReservarInicioScreen extends ConsumerStatefulWidget {
  const ReservarInicioScreen({super.key});

  @override
  ConsumerState<ReservarInicioScreen> createState() =>
      _ReservarInicioScreenState();
}

class _ReservarInicioScreenState extends ConsumerState<ReservarInicioScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(reservaProvider.notifier)
          .reiniciar(ref.read(sesionProvider)!.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titular = ref.watch(sesionProvider)!;
    final familia = ref.watch(familiaProvider);
    final personas = [titular, ...familia];
    final seleccion = ref.watch(reservaProvider).pacienteId ?? titular.id;
    final paciente = personas.firstWhere(
      (p) => p.id == seleccion,
      orElse: () => titular,
    );

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: Text(
              'Está agendando una cita para:',
              style: TextStyle(fontSize: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Material(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _elegirPaciente(personas),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      AvatarIniciales(paciente.inicial, radio: 24),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              paciente.nombre,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              paciente.parentesco,
                              style: const TextStyle(
                                color: AppColors.textoSecundario,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Cambiar',
                        style: TextStyle(
                          color: AppColors.primario,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 28, 20, 8),
            child: Text(
              '¿Cómo quiere buscar su cita?',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          OpcionTarjeta(
            titulo: 'Por área o especialidad',
            subtitulo: 'Ecografías, medicina general, matrona y más',
            icono: Icons.category_outlined,
            onTap: () => context.push('/reservar/area'),
          ),
          OpcionTarjeta(
            titulo: 'Por profesional',
            subtitulo: 'Busque a su profesional por nombre',
            icono: Icons.person_search_outlined,
            onTap: () => context.push('/reservar/profesional'),
          ),
        ],
      ),
    );
  }

  Future<void> _elegirPaciente(List<Persona> personas) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                '¿Para quién es la cita?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            for (final p in personas)
              ListTile(
                leading: AvatarIniciales(p.inicial),
                title: Text(p.nombre),
                subtitle: Text(p.parentesco),
                onTap: () => Navigator.pop(c, p.id),
              ),
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_add_alt)),
              title: const Text('Agregar familiar'),
              onTap: () {
                Navigator.pop(c);
                context.go('/menu/familia');
              },
            ),
          ],
        ),
      ),
    );
    if (id != null) ref.read(reservaProvider.notifier).paciente(id);
  }
}

// ---------------------------------------------------------------------------
// Paso 2a: área

class ReservarAreaScreen extends ConsumerWidget {
  const ReservarAreaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const TituloPantalla('¿Qué necesita agendar?'),
          for (final a in Area.values)
            OpcionTarjeta(
              titulo: a.nombre,
              subtitulo: a.descripcion,
              leading: ImagenOIcono(ruta: a.imagen, icono: iconoArea(a)),
              onTap: () {
                ref.read(reservaProvider.notifier).area(a);
                context.push('/reservar/prestacion');
              },
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 2b: profesional

class ReservarProfesionalScreen extends ConsumerStatefulWidget {
  const ReservarProfesionalScreen({super.key});

  @override
  ConsumerState<ReservarProfesionalScreen> createState() =>
      _ReservarProfesionalScreenState();
}

class _ReservarProfesionalScreenState
    extends ConsumerState<ReservarProfesionalScreen> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final favoritos = ref.watch(favoritosProvider);
    final lista =
        profesionales
            .where(
              (p) => '${p.nombre} ${p.especialidad}'.toLowerCase().contains(
                _filtro.toLowerCase(),
              ),
            )
            .toList()
          ..sort(
            (a, b) =>
                (favoritos.contains(b.id) ? 1 : 0) -
                (favoritos.contains(a.id) ? 1 : 0),
          );

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const TituloPantalla('Buscar por profesional'),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nombre o especialidad',
              ),
              onChanged: (v) => setState(() => _filtro = v),
            ),
          ),
          for (final p in lista)
            OpcionTarjeta(
              titulo: p.nombre,
              subtitulo: p.especialidad,
              leading: ImagenOIcono(
                ruta: p.foto,
                icono: Icons.person_outline,
                radio: 28,
              ),
              trailing: favoritos.contains(p.id)
                  ? const Icon(Icons.favorite, color: AppColors.error)
                  : const Icon(
                      Icons.chevron_right,
                      color: AppColors.textoSecundario,
                    ),
              onTap: () {
                ref.read(reservaProvider.notifier).profesionalFijo(p);
                context.push('/reservar/prestacion');
              },
            ),
          if (lista.isEmpty)
            const EstadoVacio(
              titulo: 'Sin resultados',
              mensaje: 'No encontramos profesionales con ese nombre.',
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 3: prestación

class ReservarPrestacionScreen extends ConsumerStatefulWidget {
  const ReservarPrestacionScreen({super.key});

  @override
  ConsumerState<ReservarPrestacionScreen> createState() =>
      _ReservarPrestacionScreenState();
}

class _ReservarPrestacionScreenState
    extends ConsumerState<ReservarPrestacionScreen> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final reserva = ref.watch(reservaProvider);
    final area = reserva.area ?? Area.ecografia;
    final lista = prestaciones
        .where(
          (p) =>
              p.area == area &&
              p.nombre.toLowerCase().contains(_filtro.toLowerCase()),
        )
        .toList();
    final grupos = <String, List<Prestacion>>{};
    for (final p in lista) {
      grupos.putIfAbsent(p.categoria ?? area.nombre, () => []).add(p);
    }

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          TituloPantalla(
            area.nombre,
            subtitulo: reserva.profesionalFijo
                ? 'Con ${reserva.profesional!.nombre}'
                : 'Seleccione la prestación',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar examen o atención',
              ),
              onChanged: (v) => setState(() => _filtro = v),
            ),
          ),
          for (final g in grupos.entries) ...[
            if (grupos.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Text(
                  g.key,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primario,
                  ),
                ),
              ),
            for (final p in g.value)
              OpcionTarjeta(
                titulo: p.nombre,
                subtitulo: [
                  if (p.requiereOrden) 'Requiere orden médica',
                  if (p.permiteVideollamada) 'Presencial o videollamada',
                ].join(' · ').ifEmpty(null),
                onTap: () {
                  ref.read(reservaProvider.notifier).prestacion(p);
                  context.push('/reservar/hora');
                },
              ),
          ],
          if (lista.isEmpty)
            const EstadoVacio(
              titulo: 'Sin resultados',
              mensaje: 'Pruebe con otro término de búsqueda.',
            ),
        ],
      ),
    );
  }
}

extension on String {
  String? ifEmpty(String? alternativa) => isEmpty ? alternativa : this;
}

// ---------------------------------------------------------------------------
// Paso 4: profesional, día y hora

class ReservarHoraScreen extends ConsumerStatefulWidget {
  const ReservarHoraScreen({super.key});

  @override
  ConsumerState<ReservarHoraScreen> createState() => _ReservarHoraScreenState();
}

class _ReservarHoraScreenState extends ConsumerState<ReservarHoraScreen> {
  late DateTime _dia;

  @override
  void initState() {
    super.initState();
    final hoy = DateTime.now();
    _dia = DateTime(hoy.year, hoy.month, hoy.day + 1);
    Future.microtask(() {
      final r = ref.read(reservaProvider);
      if (r.profesional == null && r.prestacion != null) {
        ref
            .read(reservaProvider.notifier)
            .profesional(_candidatos(r.prestacion!.area).first);
      }
    });
  }

  List<Profesional> _candidatos(Area area) =>
      profesionales.where((p) => p.areas.contains(area)).toList();

  @override
  Widget build(BuildContext context) {
    final reserva = ref.watch(reservaProvider);
    final prest = reserva.prestacion;
    if (prest == null) {
      return Scaffold(
        appBar: barraSuperior(context),
        body: const EstadoVacio(
          titulo: 'Sin prestación',
          mensaje: 'Vuelva atrás y elija una prestación.',
        ),
      );
    }
    final candidatos = reserva.profesionalFijo
        ? [reserva.profesional!]
        : _candidatos(prest.area);
    final prof = reserva.profesional ?? candidatos.first;
    final hoy = DateTime.now();
    final dias = [
      for (var i = 1; i <= 21; i++) DateTime(hoy.year, hoy.month, hoy.day + i),
    ];
    final agenda = ref.watch(agendaProvider(prof.id));
    final todas = agenda.value ?? const <DateTime>[];
    bool mismoDia(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    final horas = todas.where((h) => mismoDia(h, _dia)).toList();

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          TituloPantalla('Elija día y hora', subtitulo: prest.nombre),
          if (prest.permiteVideollamada)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SegmentedButton<Modalidad>(
                segments: const [
                  ButtonSegment(
                    value: Modalidad.presencial,
                    label: Text('Presencial'),
                    icon: Icon(Icons.place_outlined),
                  ),
                  ButtonSegment(
                    value: Modalidad.videollamada,
                    label: Text('Videollamada'),
                    icon: Icon(Icons.videocam_outlined),
                  ),
                ],
                selected: {reserva.modalidad},
                onSelectionChanged: (s) =>
                    ref.read(reservaProvider.notifier).modalidad(s.first),
              ),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Profesional',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final c in candidatos)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(c.nombre),
                      selected: c.id == prof.id,
                      onSelected: (_) =>
                          ref.read(reservaProvider.notifier).profesional(c),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(
              diaCompleto(_dia),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          SizedBox(
            height: 78,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: dias.length,
              itemBuilder: (_, i) {
                final d = dias[i];
                final sel = d == _dia;
                final libre = todas.any((h) => mismoDia(h, d));
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: libre ? () => setState(() => _dia = d) : null,
                    child: Container(
                      width: 58,
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primario : Colors.white,
                        border: Border.all(
                          color: sel ? AppColors.primario : AppColors.borde,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            const [
                              'lun',
                              'mar',
                              'mié',
                              'jue',
                              'vie',
                              'sáb',
                              'dom',
                            ][d.weekday - 1],
                            style: TextStyle(
                              color: sel
                                  ? Colors.white
                                  : (libre
                                        ? AppColors.textoSecundario
                                        : AppColors.borde),
                            ),
                          ),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: sel
                                  ? Colors.white
                                  : (libre ? AppColors.texto : AppColors.borde),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (agenda.isLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (agenda.hasError)
            EstadoVacio(
              titulo: 'No fue posible cargar la agenda',
              mensaje: '${agenda.error}',
              icono: Icons.cloud_off_outlined,
            )
          else if (horas.isEmpty)
            const EstadoVacio(
              titulo: 'Sin horas disponibles',
              mensaje: 'Elija otro día.',
              icono: Icons.event_busy_outlined,
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final h in horas)
                    ChoiceChip(
                      label: Text(
                        '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}',
                      ),
                      selected: reserva.fecha == h,
                      onSelected: (_) =>
                          ref.read(reservaProvider.notifier).fecha(h),
                    ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: BotonInferior(
        texto: 'Continuar',
        onPressed: reserva.fecha == null
            ? null
            : () => context.push('/reservar/confirmar'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 5: confirmación, preparación y orden médica

class ReservarConfirmarScreen extends ConsumerStatefulWidget {
  const ReservarConfirmarScreen({super.key});

  @override
  ConsumerState<ReservarConfirmarScreen> createState() =>
      _ReservarConfirmarScreenState();
}

class _ReservarConfirmarScreenState
    extends ConsumerState<ReservarConfirmarScreen> {
  bool _leido = false;
  bool _enviando = false;

  @override
  Widget build(BuildContext context) {
    final r = ref.watch(reservaProvider);
    final titular = ref.watch(sesionProvider)!;
    final personas = [titular, ...ref.watch(familiaProvider)];
    final paciente = personas.firstWhere(
      (p) => p.id == r.pacienteId,
      orElse: () => titular,
    );
    final prest = r.prestacion!;
    final puedeConfirmar =
        (!prest.requiereOrden || r.ordenAdjunta) &&
        (prest.preparacion == null || _leido);

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla('Confirme su cita'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Fila('Paciente', paciente.nombre),
                _Fila('Atención', prest.nombre),
                _Fila('Profesional', r.profesional!.nombre),
                _Fila('Fecha', fechaLarga(r.fecha!)),
                _Fila('Hora', hora(r.fecha!)),
                _Fila(
                  'Modalidad',
                  r.modalidad == Modalidad.presencial
                      ? 'Presencial · $direccionCentro'
                      : 'Videollamada',
                ),
              ],
            ),
          ),
          if (prest.requiereOrden) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 8),
              child: Text(
                'Orden médica',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: r.ordenAdjunta
                  ? ListTile(
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: AppColors.exito),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: const Icon(
                        Icons.check_circle,
                        color: AppColors.exito,
                      ),
                      title: const Text('orden_medica.jpg'),
                      subtitle: const Text('Adjuntada correctamente'),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () =>
                            ref.read(reservaProvider.notifier).orden(false),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: _adjuntarOrden,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Fotografiar o adjuntar orden'),
                    ),
            ),
          ],
          if (prest.preparacion != null) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 8),
              child: Text(
                'Preparación para su examen',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.alerta.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppColors.alerta.withValues(alpha: 0.4),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.alerta,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      prest.preparacion!,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
            CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              controlAffinity: ListTileControlAffinity.leading,
              value: _leido,
              onChanged: (v) => setState(() => _leido = v ?? false),
              title: const Text('He leído las indicaciones de preparación'),
            ),
          ],
        ],
      ),
      bottomNavigationBar: BotonInferior(
        texto: 'Confirmar cita',
        onPressed: puedeConfirmar && !_enviando ? () => _confirmar(r) : null,
      ),
    );
  }

  Future<void> _adjuntarOrden() async {
    if (!ref.read(backendProvider).esDemo) {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (bytes.length > 10 * 1024 * 1024) {
        if (mounted) mostrarAviso(context, 'El archivo supera los 10 MB.');
        return;
      }
      ref.read(reservaProvider.notifier).orden(true, Adjunto(f.name, bytes));
      return;
    }
    final opcion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(c, 'camara'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(c, 'galeria'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Adjuntar PDF'),
              onTap: () => Navigator.pop(c, 'pdf'),
            ),
          ],
        ),
      ),
    );
    if (opcion != null) ref.read(reservaProvider.notifier).orden(true);
  }

  Future<void> _confirmar(Reserva r) async {
    if (_enviando) return;
    setState(() => _enviando = true);
    final demo = ref.read(backendProvider).esDemo;
    final ok = await ejecutar(context, () async {
      await ref
          .read(citasProvider.notifier)
          .agendar(
            pacienteId: r.pacienteId!,
            prestacion: r.prestacion!,
            profesional: r.profesional!,
            inicio: r.fecha!,
            modalidad: r.modalidad,
            orden: r.archivoOrden,
          );
      if (demo) {
        ref
            .read(notificacionesProvider.notifier)
            .agregar(
              Notificacion(
                id: 'n${DateTime.now().microsecondsSinceEpoch}',
                titulo: 'Cita confirmada',
                mensaje:
                    '${r.prestacion!.nombre} el ${fechaLarga(r.fecha!)} a las ${hora(r.fecha!)}.',
                fecha: DateTime.now(),
              ),
            );
      } else {
        await ref.read(notificacionesProvider.notifier).cargar();
      }
    });
    if (!mounted) return;
    setState(() => _enviando = false);
    if (ok) {
      context.go('/reservar/exito');
    } else {
      ref.invalidate(agendaProvider(r.profesional!.id));
    }
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.etiqueta, this.valor);
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppColors.textoSecundario),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 6: éxito

class ReservarExitoScreen extends ConsumerWidget {
  const ReservarExitoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(reservaProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.check_circle, color: AppColors.exito, size: 84),
              const SizedBox(height: 20),
              const Text(
                '¡Su cita quedó agendada!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (r.prestacion != null && r.fecha != null)
                Text(
                  '${r.prestacion!.nombre}\n${fechaLarga(r.fecha!)} · ${hora(r.fecha!)}\n${r.profesional?.nombre ?? ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.textoSecundario,
                    height: 1.5,
                  ),
                ),
              const SizedBox(height: 12),
              const Text(
                'Le enviaremos un recordatorio el día anterior.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () => context.go('/citas'),
                child: const Text('Ver mis citas'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => context.go('/inicio'),
                child: const Text('Volver al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
