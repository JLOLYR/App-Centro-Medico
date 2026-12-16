import 'package:supabase_flutter/supabase_flutter.dart';

import 'backend.dart';
import 'demo_data.dart';
import 'models.dart';

/// Implementación con Supabase (PostgreSQL + Auth + Storage).
/// Las reglas de acceso viven en la base (supabase/migrations); la app
/// solo pide datos y la base entrega únicamente lo que corresponde.
class BackendSupabase implements Backend {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  bool get esDemo => false;

  /// Traduce errores técnicos a mensajes comprensibles.
  Future<T> _seguro<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on AuthException catch (e) {
      throw ErrorBackend(_mensajeAuth(e.message));
    } on PostgrestException catch (e) {
      throw ErrorBackend(e.message);
    } on StorageException catch (e) {
      throw ErrorBackend('No fue posible abrir el archivo (${e.message}).');
    }
  }

  String _mensajeAuth(String m) {
    final t = m.toLowerCase();
    if (t.contains('invalid login') || t.contains('invalid credentials')) {
      return 'RUT o clave incorrectos.';
    }
    if (t.contains('weak') || t.contains('password should')) {
      return 'La clave es muy débil. Use al menos 6 caracteres.';
    }
    if (t.contains('rate')) {
      return 'Demasiados intentos. Espere unos minutos.';
    }
    return m;
  }

  /// Convierte «9 1234 5678» o «+56 9 1234 5678» a formato E.164 (+569...).
  static String normalizarTelefono(String t) {
    var d = t.replaceAll(RegExp(r'\D'), '');
    if (d.length == 9) d = '56$d';
    return '+$d';
  }

  // ---------------------------------------------------------------- Sesión
  Future<Persona?> _miFicha() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final fila = await _db
        .from('pacientes')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
    return fila == null ? null : _persona(fila, 'Titular');
  }

  @override
  Future<Persona?> sesionActual() => _seguro(_miFicha);

  /// Correo interno de la cuenta (no recibe mensajes; la confirmación por
  /// correo debe estar desactivada en Supabase).
  static String correoInterno(String rutNormalizado) =>
      'p${rutNormalizado.replaceAll('-', '').toLowerCase()}@pacientes.centromedicoekos.cl';

  static String _rut(String rut) {
    final n = normalizarRut(rut);
    if (n == null) throw const ErrorBackend('El RUT no es válido.');
    return n;
  }

  @override
  Future<Persona?> ingresar(String rut, String clave) => _seguro(() async {
    await _db.auth.signInWithPassword(
      email: correoInterno(_rut(rut)),
      password: clave,
    );
    return _miFicha();
  });

  @override
  Future<Persona> crearCuenta({
    required String rut,
    required String nombre,
    required String telefono,
    required String clave,
    required bool consiento,
  }) => _seguro(() async {
    final n = _rut(rut);
    if (clave.length < 6) {
      throw const ErrorBackend('La clave debe tener al menos 6 caracteres.');
    }
    if (_db.auth.currentUser == null) {
      try {
        await _db.auth.signUp(email: correoInterno(n), password: clave);
      } on AuthException catch (e) {
        // Cuenta ya creada (por ejemplo, un registro anterior incompleto).
        if (!e.message.toLowerCase().contains('already')) rethrow;
        await _db.auth.signInWithPassword(
          email: correoInterno(n),
          password: clave,
        );
      }
    }
    if (_db.auth.currentSession == null) {
      throw const ErrorBackend(
        'La cuenta quedó pendiente de confirmación. El centro debe desactivar «Confirm email» en Supabase.',
      );
    }
    final fila = await _db.rpc(
      'vincular_cuenta',
      params: {
        'p_rut': n,
        'p_nombre': nombre,
        'p_consiento': consiento,
        'p_telefono': normalizarTelefono(telefono),
      },
    );
    return _persona(Map<String, dynamic>.from(fila as Map), 'Titular');
  });

  @override
  Future<void> cerrarSesion() => _db.auth.signOut();

  @override
  Future<void> actualizarPerfil(Persona p) => _seguro(
    () => _db
        .from('pacientes')
        .update({
          'correo': p.correo,
          'telefono': p.telefono,
          'prevision': p.prevision,
        })
        .eq('id', p.id),
  );

  // --------------------------------------------------------------- Familia
  @override
  Future<List<Persona>> familia() => _seguro(() async {
    final filas = await _db
        .from('vinculos_familiares')
        .select('parentesco, familiar:pacientes!familiar_id(*)');
    return [
      for (final f in filas)
        _persona(
          Map<String, dynamic>.from(f['familiar'] as Map),
          f['parentesco'] as String,
        ),
    ];
  });

  @override
  Future<Persona> agregarFamiliar(
    String rut,
    String nombre,
    String parentesco,
  ) => _seguro(() async {
    final fila = await _db.rpc(
      'agregar_familiar',
      params: {'p_rut': rut, 'p_nombre': nombre, 'p_parentesco': parentesco},
    );
    return _persona(Map<String, dynamic>.from(fila as Map), parentesco);
  });

  @override
  Future<void> eliminarFamiliar(String id) => _seguro(
    () => _db.from('vinculos_familiares').delete().eq('familiar_id', id),
  );

  // ---------------------------------------------------------------- Agenda
  @override
  Future<List<Cita>> citas() => _seguro(() async {
    final filas = await _db
        .from('citas')
        .select('*, prestaciones(*), profesionales(*)')
        .order('inicio', ascending: false);
    return [for (final f in filas) _cita(f)];
  });

  @override
  Future<List<DateTime>> agenda(
    String profesionalId,
    DateTime desde,
    int dias,
  ) => _seguro(() async {
    final filas = await _db.rpc(
      'agenda_disponible',
      params: {
        'p_profesional': profesionalId,
        'p_desde': _fecha(desde),
        'p_dias': dias,
      },
    );
    return [
      for (final h in filas as List) DateTime.parse(h as String).toLocal(),
    ];
  });

  @override
  Future<Cita> reservar({
    required String pacienteId,
    required Prestacion prestacion,
    required Profesional profesional,
    required DateTime inicio,
    required Modalidad modalidad,
    Adjunto? orden,
  }) => _seguro(() async {
    String? ordenPath;
    if (orden != null) {
      final limpio = orden.nombre.replaceAll(RegExp(r'[^\w.\-]'), '_');
      ordenPath =
          '$pacienteId/ordenes/${DateTime.now().millisecondsSinceEpoch}_$limpio';
      await _db.storage.from('documentos').uploadBinary(ordenPath, orden.bytes);
    }
    final fila = await _db.rpc(
      'reservar_cita',
      params: {
        'p_paciente': pacienteId,
        'p_profesional': profesional.id,
        'p_prestacion': prestacion.id,
        'p_inicio': inicio.toUtc().toIso8601String(),
        'p_modalidad': modalidad.name,
        'p_orden_path': ordenPath,
      },
    );
    final m = Map<String, dynamic>.from(fila as Map);
    return Cita(
      id: m['id'] as String,
      pacienteId: pacienteId,
      prestacion: prestacion,
      profesional: profesional,
      fecha: inicio,
      modalidad: modalidad,
      estado: EstadoCita.programada,
      ordenAdjunta: ordenPath != null,
    );
  });

  @override
  Future<void> anular(String citaId) =>
      _seguro(() => _db.rpc('anular_cita', params: {'p_cita': citaId}));

  // ------------------------------------------------------------ Resultados
  @override
  Future<List<Informe>> informes() => _seguro(() async {
    final filas = await _db
        .from('informes')
        .select('*, profesionales(nombre)')
        .order('fecha', ascending: false);
    return [
      for (final f in filas)
        Informe(
          id: f['id'] as String,
          pacienteId: f['paciente_id'] as String,
          examen: f['examen'] as String,
          fecha: DateTime.parse(f['fecha'] as String),
          medicoInformante:
              (f['profesionales'] as Map?)?['nombre'] as String? ?? '',
          hallazgos: f['hallazgos'] as String? ?? '',
          impresion: f['impresion'] as String? ?? '',
          disponible: f['estado'] == 'disponible',
          archivoPath: f['archivo_path'] as String?,
        ),
    ];
  });

  @override
  Future<List<Receta>> recetas() => _seguro(() async {
    final filas = await _db
        .from('recetas')
        .select('*, profesionales(nombre)')
        .order('fecha', ascending: false);
    return [
      for (final f in filas)
        Receta(
          id: f['id'] as String,
          pacienteId: f['paciente_id'] as String,
          profesional: (f['profesionales'] as Map?)?['nombre'] as String? ?? '',
          fecha: DateTime.parse(f['fecha'] as String),
          indicaciones: f['indicaciones'] as String? ?? '',
          folioMinsal: f['folio_minsal'] as String?,
          archivoPath: f['archivo_path'] as String?,
          vigenteHasta: f['vigente_hasta'] == null
              ? null
              : DateTime.parse(f['vigente_hasta'] as String),
        ),
    ];
  });

  @override
  Future<List<Notificacion>> notificaciones() => _seguro(() async {
    final filas = await _db
        .from('notificaciones')
        .select()
        .order('creada_en', ascending: false)
        .limit(100);
    return [
      for (final f in filas)
        Notificacion(
          id: f['id'] as String,
          titulo: f['titulo'] as String,
          mensaje: f['mensaje'] as String,
          fecha: DateTime.parse(f['creada_en'] as String).toLocal(),
          leida: f['leida'] as bool,
        ),
    ];
  });

  @override
  Future<void> marcarLeidas() => _seguro(
    () => _db.from('notificaciones').update({'leida': true}).eq('leida', false),
  );

  @override
  Future<Uri?> enlaceDocumento(
    String path, {
    String tabla = '',
    String id = '',
  }) => _seguro(() async {
    if (tabla.isNotEmpty) {
      await _db.rpc(
        'registrar_acceso',
        params: {'p_tabla': tabla, 'p_id': id, 'p_accion': 'descargar'},
      );
    }
    final url = await _db.storage.from('documentos').createSignedUrl(path, 300);
    return Uri.parse(url);
  });

  // ------------------------------------------------------------ Conversión
  static String _fecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Persona _persona(Map<String, dynamic> f, String parentesco) => Persona(
    id: f['id'] as String,
    nombre: f['nombre'] as String,
    rut: f['rut'] as String,
    parentesco: parentesco,
    correo: f['correo'] as String?,
    telefono: f['telefono'] as String?,
    prevision: f['prevision'] as String?,
  );

  static Cita _cita(Map<String, dynamic> f) {
    final pre = Map<String, dynamic>.from(f['prestaciones'] as Map);
    final pro = Map<String, dynamic>.from(f['profesionales'] as Map);
    return Cita(
      id: f['id'] as String,
      pacienteId: f['paciente_id'] as String,
      prestacion: _prestacion(pre),
      profesional: _profesional(pro),
      fecha: DateTime.parse(f['inicio'] as String).toLocal(),
      modalidad: Modalidad.values.byName(f['modalidad'] as String),
      estado: EstadoCita.values.byName(f['estado'] as String),
      sala: f['sala'] as String?,
      ordenAdjunta: f['orden_path'] != null,
    );
  }

  /// Usa el catálogo local (con imágenes) y, si el centro creó una prestación
  /// nueva en el panel, la construye desde la base.
  static Prestacion _prestacion(Map<String, dynamic> f) {
    for (final p in prestaciones) {
      if (p.id == f['id']) return p;
    }
    return Prestacion(
      id: f['id'] as String,
      nombre: f['nombre'] as String,
      area: Area.values.byName(f['area'] as String),
      categoria: f['categoria'] as String?,
      precioParticular: f['precio_particular'] as int?,
      preparacion: f['preparacion'] as String?,
      requiereOrden: f['requiere_orden'] as bool? ?? false,
      permiteVideollamada: f['permite_videollamada'] as bool? ?? false,
    );
  }

  static Profesional _profesional(Map<String, dynamic> f) {
    for (final p in profesionales) {
      if (p.id == f['id']) return p;
    }
    return Profesional(
      id: f['id'] as String,
      nombre: f['nombre'] as String,
      especialidad: f['especialidad'] as String,
      areas: {
        for (final a in (f['areas'] as List)) Area.values.byName(a as String),
      },
    );
  }
}
