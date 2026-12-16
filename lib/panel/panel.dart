import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/demo_data.dart' show nombreCentro;
import '../theme.dart';
import '../widgets/comunes.dart';

SupabaseClient get _db => Supabase.instance.client;

final _fechaLarga = DateFormat("EEEE d 'de' MMMM", 'es');
final _fechaCorta = DateFormat('dd-MM-yyyy', 'es');
final _fmtHora = DateFormat('HH:mm', 'es');

String _iso(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Muestra el mensaje de error de Supabase de forma legible.
Future<bool> _hacer(
  BuildContext context,
  Future<void> Function() f, {
  String? exito,
}) async {
  try {
    await f();
    if (exito != null && context.mounted) mostrarAviso(context, exito);
    return true;
  } on PostgrestException catch (e) {
    if (context.mounted) mostrarAviso(context, e.message);
  } on AuthException catch (e) {
    if (context.mounted) mostrarAviso(context, e.message);
  } on StorageException catch (e) {
    if (context.mounted) mostrarAviso(context, 'Archivo: ${e.message}');
  } catch (e) {
    if (context.mounted) mostrarAviso(context, '$e');
  }
  return false;
}

Future<void> _abrirArchivo(BuildContext context, String path) => _hacer(
  context,
  () async {
    final url = await _db.storage.from('documentos').createSignedUrl(path, 300);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  },
);

/// Perfil del usuario del panel.
class Usuario {
  const Usuario(this.nombre, this.rol, this.profesionalId);
  final String nombre;
  final String rol; // admin | secretaria | profesional
  final String? profesionalId;
  bool get gestiona => rol == 'admin' || rol == 'secretaria';
}

// ===========================================================================
// Aplicación y acceso

class PanelApp extends StatelessWidget {
  const PanelApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Panel · $nombreCentro',
    debugShowCheckedModeBanner: false,
    theme: construirTema(),
    locale: const Locale('es', 'CL'),
    supportedLocales: const [Locale('es', 'CL'), Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: modoDemo ? const _SinConfiguracion() : const _Puerta(),
  );
}

class _SinConfiguracion extends StatelessWidget {
  const _SinConfiguracion();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: EstadoVacio(
      titulo: 'Panel sin servidor',
      mensaje: 'Compile el panel con SUPABASE_URL y SUPABASE_KEY para conectarlo a la base del centro.',
      icono: Icons.cloud_off_outlined,
    ),
  );
}

class _Puerta extends StatelessWidget {
  const _Puerta();

  Future<Usuario?> _perfil() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final f = await _db
        .from('personal')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
    if (f == null) return null;
    return Usuario(
      f['nombre'] as String,
      f['rol'] as String,
      f['profesional_id'] as String?,
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: _db.auth.onAuthStateChange,
    builder: (context, _) {
      if (_db.auth.currentSession == null) return const _Ingreso();
      return FutureBuilder<Usuario?>(
        future: _perfil(),
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final u = s.data;
          if (u == null) {
            return Scaffold(
              body: EstadoVacio(
                titulo: 'Sin acceso al panel',
                mensaje:
                    'Su cuenta no está registrada como personal del centro.',
                icono: Icons.lock_outline,
                accion: FilledButton(
                  onPressed: () => _db.auth.signOut(),
                  child: const Text('Salir'),
                ),
              ),
            );
          }
          return _Inicio(usuario: u);
        },
      );
    },
  );
}

class _Ingreso extends StatefulWidget {
  const _Ingreso();
  @override
  State<_Ingreso> createState() => _IngresoState();
}

class _IngresoState extends State<_Ingreso> {
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  var _ocupado = false;

  Future<void> _entrar() async {
    setState(() => _ocupado = true);
    await _hacer(
      context,
      () => _db.auth.signInWithPassword(
        email: _correo.text.trim(),
        password: _clave.text,
      ),
    );
    if (mounted) setState(() => _ocupado = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.primarioClaro,
    body: Center(
      child: Card(
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: LogoCentro(tamano: 24)),
              const SizedBox(height: 8),
              const Text(
                'Panel del personal',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textoSecundario),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _correo,
                decoration: const InputDecoration(labelText: 'Correo'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _clave,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Clave'),
                onSubmitted: (_) => _entrar(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _ocupado ? null : _entrar,
                child: const Text('Ingresar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ===========================================================================
// Estructura principal

class _Inicio extends StatefulWidget {
  const _Inicio({required this.usuario});
  final Usuario usuario;
  @override
  State<_Inicio> createState() => _InicioState();
}

class _InicioState extends State<_Inicio> {
  var _seccion = 0;

  @override
  Widget build(BuildContext context) {
    final u = widget.usuario;
    final secciones = <(IconData, String, Widget)>[
      (Icons.calendar_month_outlined, 'Agenda', _Agenda(usuario: u)),
      (Icons.people_outline, 'Pacientes', _Pacientes(usuario: u)),
      (Icons.pending_actions_outlined, 'Por publicar', _Pendientes(usuario: u)),
      if (u.gestiona) (Icons.schedule_outlined, 'Horarios', const _Horarios()),
    ];
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _seccion,
            onDestinationSelected: (i) => setState(() => _seccion = i),
            labelType: NavigationRailLabelType.all,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LogoCentro(tamano: 16),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(u.nombre, style: const TextStyle(fontSize: 12)),
                      Text(
                        u.rol,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textoSecundario,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salir',
                        icon: const Icon(Icons.logout),
                        onPressed: () => _db.auth.signOut(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            destinations: [
              for (final s in secciones)
                NavigationRailDestination(icon: Icon(s.$1), label: Text(s.$2)),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: secciones[_seccion].$3),
        ],
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado(this.titulo, {this.acciones = const []});
  final String titulo;
  final List<Widget> acciones;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
        ),
        ...acciones,
      ],
    ),
  );
}

// ===========================================================================
// Agenda del día

class _Agenda extends StatefulWidget {
  const _Agenda({required this.usuario});
  final Usuario usuario;
  @override
  State<_Agenda> createState() => _AgendaState();
}

class _AgendaState extends State<_Agenda> {
  var _dia = DateTime.now();
  String? _profesional;
  late Future<List<Map<String, dynamic>>> _citas;
  List<Map<String, dynamic>> _profesionales = [];

  @override
  void initState() {
    super.initState();
    _profesional = widget.usuario.gestiona
        ? null
        : widget.usuario.profesionalId;
    _db.from('profesionales').select().order('nombre').then((p) {
      if (mounted) setState(() => _profesionales = p);
    });
    _cargar();
  }

  void _cargar() {
    final desde = DateTime(_dia.year, _dia.month, _dia.day);
    var q = _db
        .from('citas')
        .select(
          '*, pacientes(id, nombre, rut, telefono), prestaciones(nombre), profesionales(nombre)',
        )
        .gte('inicio', desde.toUtc().toIso8601String())
        .lt(
          'inicio',
          desde.add(const Duration(days: 1)).toUtc().toIso8601String(),
        );
    if (_profesional != null) q = q.eq('profesional_id', _profesional!);
    setState(() => _citas = q.order('inicio'));
  }

  Future<void> _estado(Map<String, dynamic> c, String estado) => _hacer(
    context,
    () => _db.from('citas').update({'estado': estado}).eq('id', c['id']),
  ).then((_) => _cargar());

  Future<void> _llamarBox(Map<String, dynamic> c) async {
    final sala = await _pedirTexto(context, 'Box o sala', c['sala'] as String?);
    if (sala == null || !mounted) return;
    await _hacer(context, () async {
      await _db.from('citas').update({'sala': sala}).eq('id', c['id']);
      await _db.from('notificaciones').insert({
        'paciente_id': c['paciente_id'],
        'tipo': 'llamado',
        'titulo': 'Diríjase a $sala',
        'mensaje': '¡Ya puede ingresar a su atención! Diríjase a $sala.',
      });
    }, exito: 'Paciente llamado a $sala.');
    _cargar();
  }

  Future<void> _anular(Map<String, dynamic> c) async {
    final motivo = await _pedirTexto(context, 'Motivo de anulación', null);
    if (motivo == null || !mounted) return;
    await _hacer(
      context,
      () => _db.rpc(
        'anular_cita',
        params: {'p_cita': c['id'], 'p_motivo': motivo},
      ),
      exito: 'Cita anulada.',
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Encabezado(
          'Agenda',
          acciones: [
            if (widget.usuario.gestiona)
              FilledButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => const _NuevaCita(),
                  );
                  if (ok == true) _cargar();
                },
                icon: const Icon(Icons.add),
                label: const Text('Nueva cita'),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  _dia = _dia.subtract(const Duration(days: 1));
                  _cargar();
                },
              ),
              TextButton(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _dia,
                    firstDate: DateTime(2025),
                    lastDate: DateTime(2030),
                  );
                  if (d != null) {
                    _dia = d;
                    _cargar();
                  }
                },
                child: Text(
                  _fechaLarga.format(_dia),
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  _dia = _dia.add(const Duration(days: 1));
                  _cargar();
                },
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<String?>(
                  initialValue: _profesional,
                  decoration: const InputDecoration(labelText: 'Profesional'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todos')),
                    for (final p in _profesionales)
                      DropdownMenuItem(
                        value: p['id'] as String,
                        child: Text(p['nombre'] as String),
                      ),
                  ],
                  onChanged: (v) {
                    _profesional = v;
                    _cargar();
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _citas,
            builder: (context, s) {
              if (s.hasError) {
                return EstadoVacio(titulo: 'Error', mensaje: '${s.error}');
              }
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final citas = s.data!;
              if (citas.isEmpty) {
                return const EstadoVacio(
                  titulo: 'Sin citas',
                  mensaje: 'No hay citas para este día.',
                  icono: Icons.event_available_outlined,
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: [for (final c in citas) _filaCita(c)],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _filaCita(Map<String, dynamic> c) {
    final inicio = DateTime.parse(c['inicio'] as String).toLocal();
    final pac = c['pacientes'] as Map;
    final estado = c['estado'] as String;
    final color = switch (estado) {
      'atendida' => AppColors.exito,
      'anulada' => AppColors.error,
      _ => AppColors.primario,
    };
    return Card(
      child: ListTile(
        leading: Text(
          _fmtHora.format(inicio),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        title: Text('${pac['nombre']} · ${pac['rut']}'),
        subtitle: Text(
          [
            (c['prestaciones'] as Map)['nombre'],
            (c['profesionales'] as Map)['nombre'],
            if (c['sala'] != null) c['sala'],
            if (pac['telefono'] != null) pac['telefono'],
          ].join(' · '),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Etiqueta(estado, color: color),
            PopupMenuButton<String>(
              onSelected: (v) => switch (v) {
                'atendida' => _estado(c, 'atendida'),
                'box' => _llamarBox(c),
                'anular' => _anular(c),
                'orden' => _abrirArchivo(context, c['orden_path'] as String),
                'informe' => showDialog(
                  context: context,
                  builder: (_) => _Documento(
                    tipo: 'informes',
                    pacienteId: pac['id'] as String,
                    citaId: c['id'] as String,
                    profesionalId: c['profesional_id'] as String,
                    titulo: (c['prestaciones'] as Map)['nombre'] as String,
                  ),
                ),
                'receta' => showDialog(
                  context: context,
                  builder: (_) => _Documento(
                    tipo: 'recetas',
                    pacienteId: pac['id'] as String,
                    citaId: c['id'] as String,
                    profesionalId: c['profesional_id'] as String,
                  ),
                ),
                _ => null,
              },
              itemBuilder: (_) => [
                if (estado == 'programada') ...const [
                  PopupMenuItem(value: 'box', child: Text('Llamar a box')),
                  PopupMenuItem(
                    value: 'atendida',
                    child: Text('Marcar atendida'),
                  ),
                  PopupMenuItem(value: 'anular', child: Text('Anular')),
                ],
                if (c['orden_path'] != null)
                  const PopupMenuItem(
                    value: 'orden',
                    child: Text('Ver orden médica'),
                  ),
                const PopupMenuItem(
                  value: 'informe',
                  child: Text('Subir informe'),
                ),
                const PopupMenuItem(
                  value: 'receta',
                  child: Text('Subir receta'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> _pedirTexto(
  BuildContext context,
  String titulo,
  String? inicial,
) {
  final c = TextEditingController(text: inicial);
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(titulo),
      content: TextField(controller: c, autofocus: true),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, c.text.trim()),
          child: const Text('Aceptar'),
        ),
      ],
    ),
  );
}

// ===========================================================================
// Nueva cita (secretaría)

class _NuevaCita extends StatefulWidget {
  const _NuevaCita({this.paciente});
  final Map<String, dynamic>? paciente;
  @override
  State<_NuevaCita> createState() => _NuevaCitaState();
}

class _NuevaCitaState extends State<_NuevaCita> {
  final _rut = TextEditingController();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  Map<String, dynamic>? _paciente;
  var _buscado = false;
  List<Map<String, dynamic>> _prestaciones = [];
  List<Map<String, dynamic>> _profesionales = [];
  Map<String, dynamic>? _prestacion;
  String? _profesional;
  DateTime? _dia;
  List<DateTime> _horas = [];
  DateTime? _hora;
  var _ocupado = false;

  @override
  void initState() {
    super.initState();
    _paciente = widget.paciente;
    _db
        .from('prestaciones')
        .select()
        .eq('activo', true)
        .order('nombre')
        .then((v) => mounted ? setState(() => _prestaciones = v) : null);
    _db
        .from('profesionales')
        .select()
        .eq('activo', true)
        .then((v) => mounted ? setState(() => _profesionales = v) : null);
  }

  Future<void> _buscar() => _hacer(context, () async {
    final rut = await _db.rpc('normalizar_rut', params: {'p': _rut.text});
    final p = await _db.from('pacientes').select().eq('rut', rut).maybeSingle();
    setState(() {
      _paciente = p;
      _buscado = true;
      _rut.text = rut as String;
    });
  });

  Future<void> _cargarHoras() async {
    if (_profesional == null || _dia == null) return;
    await _hacer(context, () async {
      final h = await _db.rpc(
        'horas_disponibles',
        params: {'p_profesional': _profesional, 'p_dia': _iso(_dia!)},
      );
      setState(() {
        _horas = [
          for (final x in h as List) DateTime.parse(x as String).toLocal(),
        ];
        _hora = null;
      });
    });
  }

  Future<void> _guardar() async {
    setState(() => _ocupado = true);
    final ok = await _hacer(context, () async {
      var pac = _paciente;
      pac ??= await _db
          .from('pacientes')
          .insert({
            'rut': _rut.text,
            'nombre': _nombre.text.trim(),
            'telefono': _telefono.text.trim().isEmpty
                ? null
                : _telefono.text.trim(),
          })
          .select()
          .single();
      await _db.rpc(
        'reservar_cita',
        params: {
          'p_paciente': pac['id'],
          'p_profesional': _profesional,
          'p_prestacion': _prestacion!['id'],
          'p_inicio': _hora!.toUtc().toIso8601String(),
        },
      );
    }, exito: 'Cita agendada.');
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final area = _prestacion?['area'];
    final candidatos = [
      for (final p in _profesionales)
        if (area != null && (p['areas'] as List).contains(area)) p,
    ];
    final listo =
        (_paciente != null || (_buscado && _nombre.text.trim().isNotEmpty)) &&
        _prestacion != null &&
        _profesional != null &&
        _hora != null;

    return AlertDialog(
      title: const Text('Nueva cita'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.paciente == null) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _rut,
                        decoration: const InputDecoration(labelText: 'RUT'),
                        onSubmitted: (_) => _buscar(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _buscar,
                      child: const Text('Buscar'),
                    ),
                  ],
                ),
                if (_buscado && _paciente == null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Paciente nuevo: complete sus datos.',
                    style: TextStyle(color: AppColors.alerta),
                  ),
                  TextField(
                    controller: _nombre,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  TextField(
                    controller: _telefono,
                    decoration: const InputDecoration(
                      labelText: 'Celular (para que pueda ingresar a la app)',
                      hintText: '+56 9 1234 5678',
                    ),
                  ),
                ],
              ],
              if (_paciente != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(_paciente!['nombre'] as String),
                  subtitle: Text('RUT ${_paciente!['rut']}'),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Map<String, dynamic>>(
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Prestación'),
                items: [
                  for (final p in _prestaciones)
                    DropdownMenuItem(
                      value: p,
                      child: Text(
                        p['nombre'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _prestacion = v;
                  _profesional = null;
                  _horas = [];
                  _hora = null;
                }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(_prestacion?['id']),
                decoration: const InputDecoration(labelText: 'Profesional'),
                items: [
                  for (final p in candidatos)
                    DropdownMenuItem(
                      value: p['id'] as String,
                      child: Text(p['nombre'] as String),
                    ),
                ],
                onChanged: (v) {
                  _profesional = v;
                  _cargarHoras();
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                  );
                  if (d != null) {
                    setState(() => _dia = d);
                    _cargarHoras();
                  }
                },
                icon: const Icon(Icons.event),
                label: Text(
                  _dia == null ? 'Elegir día' : _fechaLarga.format(_dia!),
                ),
              ),
              const SizedBox(height: 12),
              if (_dia != null && _profesional != null && _horas.isEmpty)
                const Text('Sin horas disponibles ese día.'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final h in _horas)
                    ChoiceChip(
                      label: Text(_fmtHora.format(h)),
                      selected: _hora == h,
                      onSelected: (_) => setState(() => _hora = h),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: listo && !_ocupado ? _guardar : null,
          child: const Text('Agendar'),
        ),
      ],
    );
  }
}

// ===========================================================================
// Subir informe o receta

class _Documento extends StatefulWidget {
  const _Documento({
    required this.tipo,
    required this.pacienteId,
    this.citaId,
    this.profesionalId,
    this.titulo,
  });

  final String tipo; // informes | recetas
  final String pacienteId;
  final String? citaId;
  final String? profesionalId;
  final String? titulo;

  @override
  State<_Documento> createState() => _DocumentoState();
}

class _DocumentoState extends State<_Documento> {
  late final _examen = TextEditingController(text: widget.titulo);
  final _impresion = TextEditingController();
  final _indicaciones = TextEditingController();
  final _folio = TextEditingController();
  DateTime _vigencia = DateTime.now().add(const Duration(days: 30));
  PlatformFile? _archivo;
  var _publicar = true;
  var _ocupado = false;
  String? _profesional;
  List<Map<String, dynamic>> _profesionales = [];

  bool get _esInforme => widget.tipo == 'informes';

  @override
  void initState() {
    super.initState();
    _profesional = widget.profesionalId;
    _db
        .from('profesionales')
        .select()
        .eq('activo', true)
        .then((v) => mounted ? setState(() => _profesionales = v) : null);
  }

  Future<void> _elegir() async {
    final f = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (f != null) setState(() => _archivo = f);
  }

  Future<void> _guardar() async {
    setState(() => _ocupado = true);
    final ok = await _hacer(
      context,
      () async {
        String? ruta;
        if (_archivo != null) {
          final bytes = await _archivo!.readAsBytes();
          ruta =
              '${widget.pacienteId}/${widget.tipo}/${DateTime.now().millisecondsSinceEpoch}.pdf';
          await _db.storage
              .from('documentos')
              .uploadBinary(
                ruta,
                bytes,
                fileOptions: const FileOptions(contentType: 'application/pdf'),
              );
        }
        final base = {
          'paciente_id': widget.pacienteId,
          'cita_id': widget.citaId,
          'profesional_id': _profesional,
          'archivo_path': ruta,
          'subido_por': _db.auth.currentUser?.id,
          'estado': _publicar ? 'disponible' : 'en_proceso',
        };
        if (_esInforme) {
          await _db.from('informes').insert({
            ...base,
            'examen': _examen.text.trim(),
            'impresion': _impresion.text.trim(),
          });
        } else {
          await _db.from('recetas').insert({
            ...base,
            'indicaciones': _indicaciones.text.trim(),
            'folio_minsal': _folio.text.trim().isEmpty
                ? null
                : _folio.text.trim(),
            'vigente_hasta': _iso(_vigencia),
          });
        }
      },
      exito: _publicar
          ? 'Publicado. El paciente fue notificado.'
          : 'Guardado sin publicar.',
    );
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final listo =
        _profesional != null &&
        (_esInforme
            ? _examen.text.trim().isNotEmpty && (_archivo != null || !_publicar)
            : _indicaciones.text.trim().isNotEmpty || _archivo != null);
    return AlertDialog(
      title: Text(_esInforme ? 'Subir informe' : 'Subir receta'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _profesional,
                decoration: const InputDecoration(labelText: 'Profesional'),
                items: [
                  for (final p in _profesionales)
                    DropdownMenuItem(
                      value: p['id'] as String,
                      child: Text(p['nombre'] as String),
                    ),
                ],
                onChanged: (v) => setState(() => _profesional = v),
              ),
              const SizedBox(height: 12),
              if (_esInforme) ...[
                TextField(
                  controller: _examen,
                  decoration: const InputDecoration(labelText: 'Examen'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _impresion,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText:
                        'Impresión diagnóstica (resumen visible en la app)',
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _indicaciones,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Indicaciones (medicamento, dosis, duración)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _folio,
                  decoration: const InputDecoration(
                    labelText: 'Folio receta electrónica MINSAL (opcional)',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _vigencia,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _vigencia = d);
                  },
                  icon: const Icon(Icons.event),
                  label: Text('Vigente hasta ${_fechaCorta.format(_vigencia)}'),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _elegir,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(
                  _archivo?.name ?? 'Adjuntar PDF firmado',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _publicar,
                onChanged: (v) => setState(() => _publicar = v ?? true),
                title: const Text('Publicar ahora y avisar al paciente'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: listo && !_ocupado ? _guardar : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

// ===========================================================================
// Pacientes

class _Pacientes extends StatefulWidget {
  const _Pacientes({required this.usuario});
  final Usuario usuario;
  @override
  State<_Pacientes> createState() => _PacientesState();
}

class _PacientesState extends State<_Pacientes> {
  final _busqueda = TextEditingController();
  List<Map<String, dynamic>> _resultados = [];
  Map<String, dynamic>? _sel;

  Future<void> _buscar() => _hacer(context, () async {
    final t = _busqueda.text.trim().replaceAll(RegExp(r'[,()]'), '');
    if (t.length < 3) return;
    final r = await _db
        .from('pacientes')
        .select()
        .or('nombre.ilike.%$t%,rut.ilike.%${t.replaceAll('.', '')}%')
        .order('nombre')
        .limit(50);
    setState(() => _resultados = r);
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        width: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Encabezado('Pacientes'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _busqueda,
                decoration: InputDecoration(
                  labelText: 'Buscar por nombre o RUT',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: _buscar,
                  ),
                ),
                onSubmitted: (_) => _buscar(),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final p in _resultados)
                    ListTile(
                      selected: _sel?['id'] == p['id'],
                      title: Text(p['nombre'] as String),
                      subtitle: Text('RUT ${p['rut']}'),
                      trailing: p['user_id'] == null
                          ? const Tooltip(
                              message: 'Sin cuenta en la app',
                              child: Icon(Icons.phonelink_off, size: 18),
                            )
                          : null,
                      onTap: () => setState(() => _sel = p),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      const VerticalDivider(width: 1),
      Expanded(
        child: _sel == null
            ? const EstadoVacio(
                titulo: 'Elija un paciente',
                mensaje: 'Busque por nombre o RUT para ver su historial.',
                icono: Icons.person_search_outlined,
              )
            : _FichaPaciente(key: ValueKey(_sel!['id']), paciente: _sel!),
      ),
    ],
  );
}

class _FichaPaciente extends StatefulWidget {
  const _FichaPaciente({super.key, required this.paciente});
  final Map<String, dynamic> paciente;
  @override
  State<_FichaPaciente> createState() => _FichaPacienteState();
}

class _FichaPacienteState extends State<_FichaPaciente> {
  late Future<List<List<Map<String, dynamic>>>> _datos;

  String get _id => widget.paciente['id'] as String;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() => setState(
    () => _datos = Future.wait([
      _db
          .from('citas')
          .select('*, prestaciones(nombre), profesionales(nombre)')
          .eq('paciente_id', _id)
          .order('inicio', ascending: false),
      _db
          .from('informes')
          .select('*, profesionales(nombre)')
          .eq('paciente_id', _id)
          .order('fecha', ascending: false),
      _db
          .from('recetas')
          .select('*, profesionales(nombre)')
          .eq('paciente_id', _id)
          .order('fecha', ascending: false),
    ]),
  );

  Future<void> _subir(String tipo) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _Documento(tipo: tipo, pacienteId: _id),
    );
    if (ok == true) _cargar();
  }

  Future<void> _publicar(String tabla, Map<String, dynamic> d) => _hacer(
    context,
    () => _db.from(tabla).update({'estado': 'disponible'}).eq('id', d['id']),
    exito: 'Publicado. El paciente fue notificado.',
  ).then((_) => _cargar());

  @override
  Widget build(BuildContext context) {
    final p = widget.paciente;
    return FutureBuilder<List<List<Map<String, dynamic>>>>(
      future: _datos,
      builder: (context, s) {
        if (s.hasError) {
          return EstadoVacio(titulo: 'Error', mensaje: '${s.error}');
        }
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final [citas, informes, recetas] = s.data!;
        Widget titulo(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 6),
          child: Text(
            t,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        );
        Widget documento(
          String tabla,
          Map<String, dynamic> d,
          String nombre,
        ) => Card(
          child: ListTile(
            title: Text(nombre),
            subtitle: Text(
              '${_fechaCorta.format(DateTime.parse(d['fecha'] as String))} · '
              '${(d['profesionales'] as Map?)?['nombre'] ?? ''}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (d['archivo_path'] != null)
                  IconButton(
                    tooltip: 'Ver PDF',
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () =>
                        _abrirArchivo(context, d['archivo_path'] as String),
                  ),
                if (d['estado'] == 'en_proceso')
                  TextButton(
                    onPressed: () => _publicar(tabla, d),
                    child: const Text('Publicar'),
                  )
                else
                  const Etiqueta('Publicado', color: AppColors.exito),
              ],
            ),
          ),
        );

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              p['nombre'] as String,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            Text(
              [
                'RUT ${p['rut']}',
                if (p['telefono'] != null) p['telefono'],
                if (p['prevision'] != null) p['prevision'],
                p['user_id'] == null ? 'Sin cuenta en la app' : 'Usa la app',
              ].join(' · '),
              style: const TextStyle(color: AppColors.textoSecundario),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => _NuevaCita(paciente: p),
                    );
                    if (ok == true) _cargar();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Agendar'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _subir('informes'),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Subir informe'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _subir('recetas'),
                  icon: const Icon(Icons.medication_outlined),
                  label: const Text('Subir receta'),
                ),
              ],
            ),
            titulo('Citas'),
            if (citas.isEmpty) const Text('Sin citas.'),
            for (final c in citas)
              ListTile(
                dense: true,
                title: Text((c['prestaciones'] as Map)['nombre'] as String),
                subtitle: Text(
                  '${_fechaCorta.format(DateTime.parse(c['inicio'] as String).toLocal())} '
                  '${_fmtHora.format(DateTime.parse(c['inicio'] as String).toLocal())} · '
                  '${(c['profesionales'] as Map)['nombre']}',
                ),
                trailing: Text(c['estado'] as String),
              ),
            titulo('Informes'),
            if (informes.isEmpty) const Text('Sin informes.'),
            for (final i in informes)
              documento('informes', i, i['examen'] as String),
            titulo('Recetas'),
            if (recetas.isEmpty) const Text('Sin recetas.'),
            for (final r in recetas)
              documento(
                'recetas',
                r,
                (r['indicaciones'] as String?)?.split('\n').first ?? 'Receta',
              ),
          ],
        );
      },
    );
  }
}

// ===========================================================================
// Documentos por publicar

class _Pendientes extends StatefulWidget {
  const _Pendientes({required this.usuario});
  final Usuario usuario;
  @override
  State<_Pendientes> createState() => _PendientesState();
}

class _PendientesState extends State<_Pendientes> {
  late Future<List<Map<String, dynamic>>> _lista;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  void _cargar() {
    var q = _db
        .from('informes')
        .select('*, pacientes(nombre, rut), profesionales(nombre)')
        .eq('estado', 'en_proceso');
    if (!widget.usuario.gestiona && widget.usuario.profesionalId != null) {
      q = q.eq('profesional_id', widget.usuario.profesionalId!);
    }
    setState(() => _lista = q.order('fecha'));
  }

  Future<void> _publicar(Map<String, dynamic> i) async {
    String? ruta = i['archivo_path'] as String?;
    if (ruta == null) {
      final f = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (f == null || !mounted) return;
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      ruta =
          '${i['paciente_id']}/informes/${DateTime.now().millisecondsSinceEpoch}.pdf';
      final ok = await _hacer(
        context,
        () => _db.storage
            .from('documentos')
            .uploadBinary(
              ruta!,
              bytes,
              fileOptions: const FileOptions(contentType: 'application/pdf'),
            ),
      );
      if (!ok || !mounted) return;
    }
    await _hacer(
      context,
      () => _db
          .from('informes')
          .update({'estado': 'disponible', 'archivo_path': ruta})
          .eq('id', i['id']),
      exito: 'Informe publicado. El paciente fue notificado.',
    );
    _cargar();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Encabezado('Informes por publicar'),
      Expanded(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _lista,
          builder: (context, s) {
            if (s.hasError) {
              return EstadoVacio(titulo: 'Error', mensaje: '${s.error}');
            }
            if (!s.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.data!.isEmpty) {
              return const EstadoVacio(
                titulo: 'Todo al día',
                mensaje: 'No hay informes pendientes de publicar.',
                icono: Icons.task_alt,
              );
            }
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final i in s.data!)
                  Card(
                    child: ListTile(
                      title: Text(i['examen'] as String),
                      subtitle: Text(
                        '${(i['pacientes'] as Map)['nombre']} · RUT ${(i['pacientes'] as Map)['rut']} · '
                        '${_fechaCorta.format(DateTime.parse(i['fecha'] as String))}',
                      ),
                      trailing: FilledButton(
                        onPressed: () => _publicar(i),
                        child: Text(
                          i['archivo_path'] == null
                              ? 'Adjuntar PDF y publicar'
                              : 'Publicar',
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );
}

// ===========================================================================
// Horarios y bloqueos (administración y secretaría)

class _Horarios extends StatefulWidget {
  const _Horarios();
  @override
  State<_Horarios> createState() => _HorariosState();
}

class _HorariosState extends State<_Horarios> {
  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  List<Map<String, dynamic>> _profesionales = [];
  String? _prof;
  Future<List<List<Map<String, dynamic>>>>? _datos;

  @override
  void initState() {
    super.initState();
    _db.from('profesionales').select().order('nombre').then((v) {
      if (!mounted) return;
      setState(() => _profesionales = v);
      if (v.isNotEmpty) _elegir(v.first['id'] as String);
    });
  }

  void _elegir(String id) => setState(() {
    _prof = id;
    _datos = Future.wait([
      _db
          .from('horarios')
          .select()
          .eq('profesional_id', id)
          .order('dia_semana')
          .order('hora_inicio'),
      _db
          .from('bloqueos')
          .select()
          .eq('profesional_id', id)
          .gte('hasta', DateTime.now().toUtc().toIso8601String())
          .order('desde'),
    ]);
  });

  Future<void> _agregarHorario() async {
    var dia = 1;
    final ini = TextEditingController(text: '10:00');
    final fin = TextEditingController(text: '18:00');
    final intervalo = TextEditingController(text: '30');
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: const Text('Agregar bloque semanal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: dia,
                decoration: const InputDecoration(labelText: 'Día'),
                items: [
                  for (var i = 0; i < 7; i++)
                    DropdownMenuItem(value: i + 1, child: Text(_dias[i])),
                ],
                onChanged: (v) => set(() => dia = v!),
              ),
              TextField(
                controller: ini,
                decoration: const InputDecoration(labelText: 'Desde (HH:MM)'),
              ),
              TextField(
                controller: fin,
                decoration: const InputDecoration(labelText: 'Hasta (HH:MM)'),
              ),
              TextField(
                controller: intervalo,
                decoration: const InputDecoration(
                  labelText: 'Duración de cada hora (minutos)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _hacer(
      context,
      () => _db.from('horarios').insert({
        'profesional_id': _prof,
        'dia_semana': dia,
        'hora_inicio': ini.text.trim(),
        'hora_fin': fin.text.trim(),
        'intervalo_min': int.tryParse(intervalo.text) ?? 30,
      }),
    );
    _elegir(_prof!);
  }

  Future<void> _agregarBloqueo() async {
    final rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Días sin atención',
    );
    if (rango == null || !mounted) return;
    final motivo = await _pedirTexto(
      context,
      'Motivo (vacaciones, permiso…)',
      null,
    );
    if (motivo == null || !mounted) return;
    await _hacer(
      context,
      () => _db.from('bloqueos').insert({
        'profesional_id': _prof,
        'desde': rango.start.toUtc().toIso8601String(),
        'hasta': rango.end
            .add(const Duration(days: 1))
            .toUtc()
            .toIso8601String(),
        'motivo': motivo,
      }),
    );
    _elegir(_prof!);
  }

  Future<void> _borrar(String tabla, Object id) async {
    await _hacer(context, () => _db.from(tabla).delete().eq('id', id));
    _elegir(_prof!);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      const _Encabezado('Horarios de atención'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: DropdownButtonFormField<String>(
          key: ValueKey(_profesionales.length),
          initialValue: _prof,
          decoration: const InputDecoration(labelText: 'Profesional'),
          items: [
            for (final p in _profesionales)
              DropdownMenuItem(
                value: p['id'] as String,
                child: Text(p['nombre'] as String),
              ),
          ],
          onChanged: (v) => _elegir(v!),
        ),
      ),
      if (_datos != null)
        FutureBuilder<List<List<Map<String, dynamic>>>>(
          future: _datos,
          builder: (context, s) {
            if (!s.hasData) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final [horarios, bloqueos] = s.data!;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Bloques semanales',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _agregarHorario,
                        icon: const Icon(Icons.add),
                        label: const Text('Agregar'),
                      ),
                    ],
                  ),
                  for (final h in horarios)
                    ListTile(
                      dense: true,
                      leading: Text(_dias[(h['dia_semana'] as int) - 1]),
                      title: Text(
                        '${(h['hora_inicio'] as String).substring(0, 5)} a '
                        '${(h['hora_fin'] as String).substring(0, 5)} · '
                        'horas de ${h['intervalo_min']} min',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _borrar('horarios', h['id'] as Object),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Días bloqueados',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _agregarBloqueo,
                        icon: const Icon(Icons.block),
                        label: const Text('Bloquear días'),
                      ),
                    ],
                  ),
                  if (bloqueos.isEmpty) const Text('Sin bloqueos próximos.'),
                  for (final b in bloqueos)
                    ListTile(
                      dense: true,
                      title: Text(
                        '${_fechaCorta.format(DateTime.parse(b['desde'] as String).toLocal())} al '
                        '${_fechaCorta.format(DateTime.parse(b['hasta'] as String).toLocal().subtract(const Duration(days: 1)))}',
                      ),
                      subtitle: Text(b['motivo'] as String? ?? ''),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _borrar('bloqueos', b['id'] as Object),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
    ],
  );
}
