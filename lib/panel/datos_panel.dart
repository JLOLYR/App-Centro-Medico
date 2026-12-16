import 'dart:async';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/demo_data.dart' as demo;
import '../data/models.dart';

typedef Fila = Map<String, dynamic>;

/// Perfil del usuario del panel.
class Usuario {
  const Usuario(this.nombre, this.rol, this.profesionalId);
  final String nombre;
  final String rol; // admin | secretaria | profesional
  final String? profesionalId;
  bool get gestiona => rol == 'admin' || rol == 'secretaria';
}

/// Acceso a datos del panel. Las filas tienen la misma forma que entrega
/// Supabase, para que las pantallas no dependan de la implementación.
abstract class PanelDatos {
  bool get esDemo;

  // Sesión
  Stream<void> get cambiosSesion;
  bool get sesionAbierta;
  String? get uid;
  Future<Usuario?> perfil();
  Future<void> ingresar(String correo, String clave);
  Future<void> salir();

  // Catálogo
  Future<List<Fila>> profesionales();
  Future<List<Fila>> prestaciones();

  // Agenda
  Future<List<Fila>> citasDelDia(DateTime dia, String? profesionalId);
  Future<List<DateTime>> horasDisponibles(String profesionalId, DateTime dia);
  Future<void> reservar(
    String pacienteId,
    String profesionalId,
    String prestacionId,
    DateTime inicio,
  );
  Future<void> anularCita(String id, String motivo);
  Future<void> notificar(Fila aviso);

  // Pacientes
  Future<String> normalizarRut(String rut);
  Future<Fila?> pacientePorRut(String rut);
  Future<Fila> crearPaciente(Fila datos);
  Future<List<Fila>> buscarPacientes(String texto);
  Future<List<Fila>> citasPaciente(String id);
  Future<List<Fila>> informesPaciente(String id);
  Future<List<Fila>> recetasPaciente(String id);
  Future<List<Fila>> informesPendientes(String? profesionalId);

  // Horarios
  Future<List<Fila>> horarios(String profesionalId);
  Future<List<Fila>> bloqueos(String profesionalId);

  // Genéricos
  Future<void> insertar(String tabla, Fila datos);
  Future<void> actualizar(String tabla, Object id, Fila cambios);
  Future<void> borrar(String tabla, Object id);
  Future<void> subirPdf(String ruta, Uint8List bytes);

  /// Enlace temporal al archivo, o `null` si no hay archivo real.
  Future<Uri?> urlArchivo(String ruta);
}

// ===========================================================================
// Supabase

class PanelSupabase implements PanelDatos {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  bool get esDemo => false;
  @override
  Stream<void> get cambiosSesion => _db.auth.onAuthStateChange;
  @override
  bool get sesionAbierta => _db.auth.currentSession != null;
  @override
  String? get uid => _db.auth.currentUser?.id;

  @override
  Future<Usuario?> perfil() async {
    if (uid == null) return null;
    final f = await _db
        .from('personal')
        .select()
        .eq('user_id', uid!)
        .maybeSingle();
    if (f == null) return null;
    return Usuario(
      f['nombre'] as String,
      f['rol'] as String,
      f['profesional_id'] as String?,
    );
  }

  @override
  Future<void> ingresar(String correo, String clave) =>
      _db.auth.signInWithPassword(email: correo, password: clave);
  @override
  Future<void> salir() => _db.auth.signOut();

  @override
  Future<List<Fila>> profesionales() =>
      _db.from('profesionales').select().eq('activo', true).order('nombre');
  @override
  Future<List<Fila>> prestaciones() =>
      _db.from('prestaciones').select().eq('activo', true).order('nombre');

  @override
  Future<List<Fila>> citasDelDia(DateTime dia, String? profesionalId) {
    final desde = DateTime(dia.year, dia.month, dia.day);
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
    if (profesionalId != null) q = q.eq('profesional_id', profesionalId);
    return q.order('inicio');
  }

  @override
  Future<List<DateTime>> horasDisponibles(
    String profesionalId,
    DateTime dia,
  ) async {
    final h = await _db.rpc(
      'horas_disponibles',
      params: {
        'p_profesional': profesionalId,
        'p_dia': DateFormat('yyyy-MM-dd').format(dia),
      },
    );
    return [for (final x in h as List) DateTime.parse(x as String).toLocal()];
  }

  @override
  Future<void> reservar(
    String pacienteId,
    String profesionalId,
    String prestacionId,
    DateTime inicio,
  ) => _db.rpc(
    'reservar_cita',
    params: {
      'p_paciente': pacienteId,
      'p_profesional': profesionalId,
      'p_prestacion': prestacionId,
      'p_inicio': inicio.toUtc().toIso8601String(),
    },
  );

  @override
  Future<void> anularCita(String id, String motivo) =>
      _db.rpc('anular_cita', params: {'p_cita': id, 'p_motivo': motivo});

  @override
  Future<void> notificar(Fila aviso) =>
      _db.from('notificaciones').insert(aviso);

  @override
  Future<String> normalizarRut(String rut) async =>
      await _db.rpc('normalizar_rut', params: {'p': rut}) as String;

  @override
  Future<Fila?> pacientePorRut(String rut) =>
      _db.from('pacientes').select().eq('rut', rut).maybeSingle();

  @override
  Future<Fila> crearPaciente(Fila datos) =>
      _db.from('pacientes').insert(datos).select().single();

  @override
  Future<List<Fila>> buscarPacientes(String t) => _db
      .from('pacientes')
      .select()
      .or('nombre.ilike.%$t%,rut.ilike.%${t.replaceAll('.', '')}%')
      .order('nombre')
      .limit(50);

  @override
  Future<List<Fila>> citasPaciente(String id) => _db
      .from('citas')
      .select('*, prestaciones(nombre), profesionales(nombre)')
      .eq('paciente_id', id)
      .order('inicio', ascending: false);

  @override
  Future<List<Fila>> informesPaciente(String id) => _db
      .from('informes')
      .select('*, profesionales(nombre)')
      .eq('paciente_id', id)
      .order('fecha', ascending: false);

  @override
  Future<List<Fila>> recetasPaciente(String id) => _db
      .from('recetas')
      .select('*, profesionales(nombre)')
      .eq('paciente_id', id)
      .order('fecha', ascending: false);

  @override
  Future<List<Fila>> informesPendientes(String? profesionalId) {
    var q = _db
        .from('informes')
        .select('*, pacientes(nombre, rut), profesionales(nombre)')
        .eq('estado', 'en_proceso');
    if (profesionalId != null) q = q.eq('profesional_id', profesionalId);
    return q.order('fecha');
  }

  @override
  Future<List<Fila>> horarios(String profesionalId) => _db
      .from('horarios')
      .select()
      .eq('profesional_id', profesionalId)
      .order('dia_semana')
      .order('hora_inicio');

  @override
  Future<List<Fila>> bloqueos(String profesionalId) => _db
      .from('bloqueos')
      .select()
      .eq('profesional_id', profesionalId)
      .gte('hasta', DateTime.now().toUtc().toIso8601String())
      .order('desde');

  @override
  Future<void> insertar(String tabla, Fila datos) =>
      _db.from(tabla).insert(datos);
  @override
  Future<void> actualizar(String tabla, Object id, Fila cambios) =>
      _db.from(tabla).update(cambios).eq('id', id);
  @override
  Future<void> borrar(String tabla, Object id) =>
      _db.from(tabla).delete().eq('id', id);

  @override
  Future<void> subirPdf(String ruta, Uint8List bytes) => _db.storage
      .from('documentos')
      .uploadBinary(
        ruta,
        bytes,
        fileOptions: const FileOptions(contentType: 'application/pdf'),
      );

  @override
  Future<Uri?> urlArchivo(String ruta) async => Uri.parse(
    await _db.storage.from('documentos').createSignedUrl(ruta, 300),
  );
}

// ===========================================================================
// Vista previa con datos de ejemplo (sin servidor)

class PanelDemo implements PanelDatos {
  PanelDemo() {
    _sembrar();
  }

  final _sesion = StreamController<void>.broadcast();
  var _abierta = false;
  var _sec = 0;
  String _id(String p) => '$p${++_sec}';

  final _pacientes = <Fila>[];
  final _citas = <Fila>[];
  final _informes = <Fila>[];
  final _recetas = <Fila>[];
  final _horarios = <Fila>[];
  final _bloqueos = <Fila>[];

  @override
  bool get esDemo => true;
  @override
  Stream<void> get cambiosSesion => _sesion.stream;
  @override
  bool get sesionAbierta => _abierta;
  @override
  String? get uid => _abierta ? 'demo' : null;

  /// Perfil con el que se entra a la vista previa (se elige al ingresar).
  late Usuario usuario = perfilesDemo.first;

  /// Perfiles disponibles en la vista previa: secretaría y cada profesional.
  late final List<Usuario> perfilesDemo = [
    const Usuario('Secretaría (ejemplo)', 'secretaria', null),
    for (final p in demo.profesionales) Usuario(p.nombre, 'profesional', p.id),
  ];

  @override
  Future<Usuario?> perfil() async => usuario;
  @override
  Future<void> ingresar(String correo, String clave) async {
    _abierta = true;
    _sesion.add(null);
  }

  @override
  Future<void> salir() async {
    _abierta = false;
    _sesion.add(null);
  }

  // ------------------------------------------------------------ Catálogo
  Fila _prof(Profesional p) => {
    'id': p.id,
    'nombre': p.nombre,
    'especialidad': p.especialidad,
    'areas': [for (final a in p.areas) a.name],
    'activo': true,
  };
  Fila _prest(Prestacion p) => {
    'id': p.id,
    'nombre': p.nombre,
    'area': p.area.name,
    'activo': true,
  };

  @override
  Future<List<Fila>> profesionales() async => [
    for (final p in demo.profesionales) _prof(p),
  ];
  @override
  Future<List<Fila>> prestaciones() async => [
    for (final p in demo.prestaciones) _prest(p),
  ]..sort((a, b) => (a['nombre'] as String).compareTo(b['nombre'] as String));

  String _nombreProf(String? id) =>
      id == null ? '' : demo.profesionalPorId(id).nombre;
  Fila _paciente(String id) => _pacientes.firstWhere((p) => p['id'] == id);

  Fila _citaCompleta(Fila c) => {
    ...c,
    'pacientes': _paciente(c['paciente_id'] as String),
    'prestaciones': {
      'nombre': demo.prestacionPorId(c['prestacion_id'] as String).nombre,
    },
    'profesionales': {'nombre': _nombreProf(c['profesional_id'] as String)},
  };

  Fila _docCompleto(Fila d) => {
    ...d,
    'pacientes': _paciente(d['paciente_id'] as String),
    'profesionales': {'nombre': _nombreProf(d['profesional_id'] as String?)},
  };

  // -------------------------------------------------------------- Agenda
  bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  DateTime _inicio(Fila c) => DateTime.parse(c['inicio'] as String).toLocal();

  @override
  Future<List<Fila>> citasDelDia(DateTime dia, String? profesionalId) async => [
    for (final c in _citas)
      if (_mismoDia(_inicio(c), dia) &&
          (profesionalId == null || c['profesional_id'] == profesionalId))
        _citaCompleta(c),
  ]..sort((a, b) => (a['inicio'] as String).compareTo(b['inicio'] as String));

  @override
  Future<List<DateTime>> horasDisponibles(
    String profesionalId,
    DateTime dia,
  ) async {
    final ahora = DateTime.now();
    DateTime hora(String hhmm) {
      final p = hhmm.split(':');
      return DateTime(
        dia.year,
        dia.month,
        dia.day,
        int.parse(p[0]),
        int.parse(p[1]),
      );
    }

    final libres = <DateTime>[];
    for (final h in _horarios) {
      if (h['profesional_id'] != profesionalId ||
          h['dia_semana'] != dia.weekday) {
        continue;
      }
      final paso = Duration(minutes: h['intervalo_min'] as int);
      final fin = hora(h['hora_fin'] as String);
      for (
        var t = hora(h['hora_inicio'] as String);
        !t.add(paso).isAfter(fin);
        t = t.add(paso)
      ) {
        final ocupada = _citas.any(
          (c) =>
              c['profesional_id'] == profesionalId &&
              c['estado'] != 'anulada' &&
              _inicio(c) == t,
        );
        final bloqueada = _bloqueos.any(
          (b) =>
              b['profesional_id'] == profesionalId &&
              !t.isBefore(DateTime.parse(b['desde'] as String).toLocal()) &&
              t.isBefore(DateTime.parse(b['hasta'] as String).toLocal()),
        );
        if (t.isAfter(ahora) && !ocupada && !bloqueada) libres.add(t);
      }
    }
    return libres..sort();
  }

  @override
  Future<void> reservar(
    String pacienteId,
    String profesionalId,
    String prestacionId,
    DateTime inicio,
  ) async {
    _citas.add({
      'id': _id('c'),
      'paciente_id': pacienteId,
      'profesional_id': profesionalId,
      'prestacion_id': prestacionId,
      'inicio': inicio.toUtc().toIso8601String(),
      'estado': 'programada',
      'sala': null,
      'orden_path': null,
    });
  }

  @override
  Future<void> anularCita(String id, String motivo) =>
      actualizar('citas', id, {'estado': 'anulada'});
  @override
  Future<void> notificar(Fila aviso) async {}

  // ----------------------------------------------------------- Pacientes
  @override
  Future<String> normalizarRut(String rut) async {
    final l = rut.toUpperCase().replaceAll(RegExp(r'[^0-9K]'), '');
    if (l.length < 2) throw Exception('RUT inválido');
    return '${l.substring(0, l.length - 1)}-${l[l.length - 1]}';
  }

  @override
  Future<Fila?> pacientePorRut(String rut) async {
    for (final p in _pacientes) {
      if (p['rut'] == rut) return p;
    }
    return null;
  }

  @override
  Future<Fila> crearPaciente(Fila datos) async {
    final p = {'id': _id('u'), 'user_id': null, 'prevision': null, ...datos};
    _pacientes.add(p);
    return p;
  }

  @override
  Future<List<Fila>> buscarPacientes(String t) async {
    final q = t.toLowerCase().replaceAll('.', '');
    return [
      for (final p in _pacientes)
        if ((p['nombre'] as String).toLowerCase().contains(q) ||
            (p['rut'] as String).toLowerCase().contains(q))
          p,
    ];
  }

  @override
  Future<List<Fila>> citasPaciente(String id) async => [
    for (final c in _citas)
      if (c['paciente_id'] == id) _citaCompleta(c),
  ]..sort((a, b) => (b['inicio'] as String).compareTo(a['inicio'] as String));

  @override
  Future<List<Fila>> informesPaciente(String id) async => [
    for (final d in _informes)
      if (d['paciente_id'] == id) _docCompleto(d),
  ];

  @override
  Future<List<Fila>> recetasPaciente(String id) async => [
    for (final d in _recetas)
      if (d['paciente_id'] == id) _docCompleto(d),
  ];

  @override
  Future<List<Fila>> informesPendientes(String? profesionalId) async => [
    for (final d in _informes)
      if (d['estado'] == 'en_proceso' &&
          (profesionalId == null || d['profesional_id'] == profesionalId))
        _docCompleto(d),
  ];

  // ------------------------------------------------------------ Horarios
  @override
  Future<List<Fila>> horarios(String profesionalId) async => [
    for (final h in _horarios)
      if (h['profesional_id'] == profesionalId) h,
  ];

  @override
  Future<List<Fila>> bloqueos(String profesionalId) async => [
    for (final b in _bloqueos)
      if (b['profesional_id'] == profesionalId) b,
  ];

  // ----------------------------------------------------------- Genéricos
  List<Fila> _tabla(String t) => switch (t) {
    'citas' => _citas,
    'informes' => _informes,
    'recetas' => _recetas,
    'horarios' => _horarios,
    'bloqueos' => _bloqueos,
    'pacientes' => _pacientes,
    _ => <Fila>[],
  };

  @override
  Future<void> insertar(String tabla, Fila datos) async {
    final fila = {'id': _id(tabla[0]), ...datos};
    if (tabla == 'informes' || tabla == 'recetas') {
      fila['fecha'] ??= DateFormat('yyyy-MM-dd').format(DateTime.now());
    }
    if (tabla == 'horarios') {
      for (final k in ['hora_inicio', 'hora_fin']) {
        final v = fila[k] as String;
        fila[k] = v.length == 5 ? '$v:00' : v;
      }
    }
    _tabla(tabla).add(fila);
  }

  @override
  Future<void> actualizar(String tabla, Object id, Fila cambios) async {
    for (final f in _tabla(tabla)) {
      if (f['id'] == id) f.addAll(cambios);
    }
  }

  @override
  Future<void> borrar(String tabla, Object id) async =>
      _tabla(tabla).removeWhere((f) => f['id'] == id);

  @override
  Future<void> subirPdf(String ruta, Uint8List bytes) async {}

  @override
  Future<Uri?> urlArchivo(String ruta) async => null;

  // -------------------------------------------------------------- Semilla
  void _sembrar() {
    const personas = [
      ('Camila Fuentes Araya', '12345678-5', '+56 9 1234 5678', 'Fonasa', true),
      ('Tomás Fuentes Araya', '23456789-0', null, 'Fonasa', false),
      ('Rosa Araya Gutiérrez', '6543210-K', '+56 9 2222 3333', 'Fonasa', true),
      (
        'Matías Soto Cárcamo',
        '18765432-1',
        '+56 9 4444 5555',
        'Consalud',
        true,
      ),
      (
        'Valentina Muñoz Paillalef',
        '20111222-3',
        '+56 9 6666 7777',
        'Particular',
        false,
      ),
      (
        'Jorge Huenchullán Ríos',
        '9876543-2',
        '+56 9 8888 9999',
        'Fonasa',
        true,
      ),
      (
        'Francisca Lagos Vera',
        '17222333-4',
        '+56 9 3131 2121',
        'Banmédica',
        true,
      ),
    ];
    for (final (n, r, t, pr, app) in personas) {
      _pacientes.add({
        'id': _id('u'),
        'nombre': n,
        'rut': r,
        'telefono': t,
        'prevision': pr,
        'user_id': app ? 'cuenta' : null,
      });
    }
    String pac(int i) => _pacientes[i]['id'] as String;

    // Agenda: hoy (o el próximo día hábil) y los dos días hábiles siguientes.
    var dia = DateTime.now();
    final dias = <DateTime>[];
    while (dias.length < 3) {
      if (dia.weekday <= 5) dias.add(DateTime(dia.year, dia.month, dia.day));
      dia = dia.add(const Duration(days: 1));
    }
    const plan = [
      // (día, hora, minuto, paciente, profesional, prestación, estado, sala)
      (0, 10, 0, 0, 'p1', 'eco-abd', 'atendida', 'Box de ecografía'),
      (0, 10, 30, 3, 'p1', 'eco-me', 'programada', null),
      (0, 11, 0, 6, 'p1', 'eco-mam', 'programada', null),
      (0, 11, 30, 5, 'p2', 'mg-cronicas', 'programada', null),
      (0, 12, 0, 2, 'p2', 'mg-consulta', 'anulada', null),
      (0, 15, 0, 1, 'p5', 'fono-lenguaje', 'programada', null),
      (0, 16, 30, 4, 'p6', 'psi-adulto', 'programada', null),
      (1, 10, 0, 2, 'p1', 'eco-tiro', 'programada', null),
      (1, 12, 30, 6, 'p3', 'mat-pap', 'programada', null),
      (1, 17, 0, 3, 'p4', 'kine-rehab', 'programada', null),
      (2, 11, 0, 0, 'p2', 'mg-consulta', 'programada', null),
    ];
    final ids = {for (final p in demo.prestaciones) p.id};
    for (final (d, h, m, p, prof, prest, estado, sala) in plan) {
      final id = ids.contains(prest)
          ? prest
          : demo.prestaciones
                .firstWhere(
                  (x) => x.area == demo.profesionalPorId(prof).areas.first,
                )
                .id;
      _citas.add({
        'id': _id('c'),
        'paciente_id': pac(p),
        'profesional_id': prof,
        'prestacion_id': id,
        'inicio': DateTime(
          dias[d].year,
          dias[d].month,
          dias[d].day,
          h,
          m,
        ).toUtc().toIso8601String(),
        'estado': estado,
        'sala': sala,
        'orden_path': prof == 'p1' ? 'ejemplo/orden.pdf' : null,
      });
    }

    final hoy = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _informes.addAll([
      {
        'id': _id('i'),
        'paciente_id': pac(0),
        'profesional_id': 'p1',
        'examen': 'Ecografía abdominal',
        'fecha': hoy,
        'estado': 'en_proceso',
        'archivo_path': null,
      },
      {
        'id': _id('i'),
        'paciente_id': pac(3),
        'profesional_id': 'p1',
        'examen': 'Ecografía músculo esquelética de rodilla',
        'fecha': hoy,
        'estado': 'en_proceso',
        'archivo_path': 'ejemplo/informe.pdf',
      },
      {
        'id': _id('i'),
        'paciente_id': pac(0),
        'profesional_id': 'p1',
        'examen': 'Ecografía músculo esquelética de hombro derecho',
        'fecha': DateFormat('yyyy-MM-dd')
            .format(DateTime.now().subtract(const Duration(days: 7))),
        'estado': 'disponible',
        'archivo_path': 'ejemplo/informe.pdf',
      },
    ]);
    _recetas.add({
      'id': _id('r'),
      'paciente_id': pac(0),
      'profesional_id': 'p2',
      'indicaciones': 'Paracetamol 500 mg cada 8 horas por 5 días',
      'fecha': DateFormat('yyyy-MM-dd')
          .format(DateTime.now().subtract(const Duration(days: 3))),
      'estado': 'disponible',
      'archivo_path': 'ejemplo/receta.pdf',
    });
    for (final p in demo.profesionales) {
      for (var d = 1; d <= 5; d++) {
        _horarios.add({
          'id': _id('h'),
          'profesional_id': p.id,
          'dia_semana': d,
          'hora_inicio': '10:00:00',
          'hora_fin': '18:00:00',
          'intervalo_min': 30,
        });
      }
    }
    final vac = DateTime.now().add(const Duration(days: 20));
    _bloqueos.add({
      'id': _id('b'),
      'profesional_id': 'p1',
      'desde': DateTime(vac.year, vac.month, vac.day).toUtc().toIso8601String(),
      'hasta': DateTime(
        vac.year,
        vac.month,
        vac.day + 5,
      ).toUtc().toIso8601String(),
      'motivo': 'Vacaciones',
    });
  }
}
