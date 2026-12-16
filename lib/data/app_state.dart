import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backend.dart';
import 'demo_data.dart';
import 'models.dart';

/// Servidor activo: demostración local o Supabase (ver lib/config.dart).
final backendProvider = Provider<Backend>((ref) => crearBackend());

bool _demo(Ref ref) => ref.read(backendProvider).esDemo;

/// Estado de sesión: `null` cuando no hay usuario autenticado.
class SesionNotifier extends Notifier<Persona?> {
  @override
  Persona? build() => null;

  /// Inicio de sesión de demostración (sin servidor).
  void iniciar() => state = titularDemo;

  /// Abre la sesión con la ficha obtenida del servidor y carga sus datos.
  Future<void> abrir(Persona p) async {
    state = p;
    if (!_demo(ref)) await cargarDatosPaciente(ref);
  }

  Future<void> cerrar() async {
    await ref.read(backendProvider).cerrarSesion();
    state = null;
  }

  Future<void> actualizar(Persona p) async {
    await ref.read(backendProvider).actualizarPerfil(p);
    state = p;
  }
}

final sesionProvider = NotifierProvider<SesionNotifier, Persona?>(
  SesionNotifier.new,
);

/// Carga (o recarga) todo lo del paciente desde el servidor.
Future<void> cargarDatosPaciente(Ref ref) async {
  await Future.wait([
    ref.read(familiaProvider.notifier).cargar(),
    ref.read(citasProvider.notifier).cargar(),
    ref.read(informesProvider.notifier).cargar(),
    ref.read(recetasProvider.notifier).cargar(),
    ref.read(notificacionesProvider.notifier).cargar(),
  ]);
}

class TelefonoVerificadoNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void verificar() => state = true;
}

final telefonoVerificadoProvider =
    NotifierProvider<TelefonoVerificadoNotifier, bool>(
      TelefonoVerificadoNotifier.new,
    );

class FamiliaNotifier extends Notifier<List<Persona>> {
  @override
  List<Persona> build() => _demo(ref) ? List.of(familiaDemo) : [];

  Future<void> cargar() async =>
      state = await ref.read(backendProvider).familia();

  Future<Persona> agregar(String rut, String nombre, String parentesco) async {
    final p = await ref
        .read(backendProvider)
        .agregarFamiliar(rut, nombre, parentesco);
    state = [...state, p];
    return p;
  }

  Future<void> eliminar(String id) async {
    await ref.read(backendProvider).eliminarFamiliar(id);
    state = state.where((p) => p.id != id).toList();
  }
}

final familiaProvider = NotifierProvider<FamiliaNotifier, List<Persona>>(
  FamiliaNotifier.new,
);

class CitasNotifier extends Notifier<List<Cita>> {
  @override
  List<Cita> build() => _demo(ref) ? citasDemo() : [];

  Future<void> cargar() async =>
      state = await ref.read(backendProvider).citas();

  Future<Cita> agendar({
    required String pacienteId,
    required Prestacion prestacion,
    required Profesional profesional,
    required DateTime inicio,
    required Modalidad modalidad,
    Adjunto? orden,
  }) async {
    final c = await ref
        .read(backendProvider)
        .reservar(
          pacienteId: pacienteId,
          prestacion: prestacion,
          profesional: profesional,
          inicio: inicio,
          modalidad: modalidad,
          orden: orden,
        );
    state = [...state, c];
    ref.invalidate(agendaProvider(profesional.id));
    return c;
  }

  Future<void> anular(String id) async {
    await ref.read(backendProvider).anular(id);
    state = [
      for (final c in state)
        if (c.id == id) c.copyWith(estado: EstadoCita.anulada) else c,
    ];
  }
}

final citasProvider = NotifierProvider<CitasNotifier, List<Cita>>(
  CitasNotifier.new,
);

/// Horas libres de un profesional para los próximos 21 días.
final agendaProvider = FutureProvider.family<List<DateTime>, String>((
  ref,
  profesionalId,
) {
  final hoy = DateTime.now();
  return ref
      .read(backendProvider)
      .agenda(profesionalId, DateTime(hoy.year, hoy.month, hoy.day + 1), 21);
});

class InformesNotifier extends Notifier<List<Informe>> {
  @override
  List<Informe> build() => _demo(ref) ? informesDemo() : [];

  Future<void> cargar() async =>
      state = await ref.read(backendProvider).informes();
}

final informesProvider = NotifierProvider<InformesNotifier, List<Informe>>(
  InformesNotifier.new,
);

class RecetasNotifier extends Notifier<List<Receta>> {
  @override
  List<Receta> build() => _demo(ref) ? recetasDemo() : [];

  Future<void> cargar() async =>
      state = await ref.read(backendProvider).recetas();
}

final recetasProvider = NotifierProvider<RecetasNotifier, List<Receta>>(
  RecetasNotifier.new,
);

class NotificacionesNotifier extends Notifier<List<Notificacion>> {
  @override
  List<Notificacion> build() => _demo(ref) ? notificacionesDemo() : [];

  Future<void> cargar() async =>
      state = await ref.read(backendProvider).notificaciones();

  void agregar(Notificacion n) => state = [n, ...state];
  Future<void> marcarTodasLeidas() async {
    state = [for (final n in state) n.marcarLeida()];
    await ref.read(backendProvider).marcarLeidas();
  }
}

final notificacionesProvider =
    NotifierProvider<NotificacionesNotifier, List<Notificacion>>(
      NotificacionesNotifier.new,
    );

final noLeidasProvider = Provider<int>(
  (ref) => ref.watch(notificacionesProvider).where((n) => !n.leida).length,
);

class AjustesNotificaciones {
  const AjustesNotificaciones({
    this.recordatorios = true,
    this.llamadoBox = true,
    this.informes = true,
    this.novedades = false,
  });
  final bool recordatorios;
  final bool llamadoBox;
  final bool informes;
  final bool novedades;
}

class AjustesNotifier extends Notifier<AjustesNotificaciones> {
  @override
  AjustesNotificaciones build() => const AjustesNotificaciones();

  void set({
    bool? recordatorios,
    bool? llamadoBox,
    bool? informes,
    bool? novedades,
  }) => state = AjustesNotificaciones(
    recordatorios: recordatorios ?? state.recordatorios,
    llamadoBox: llamadoBox ?? state.llamadoBox,
    informes: informes ?? state.informes,
    novedades: novedades ?? state.novedades,
  );
}

final ajustesProvider =
    NotifierProvider<AjustesNotifier, AjustesNotificaciones>(
      AjustesNotifier.new,
    );

class FavoritosNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {'p1', 'p3'};

  void alternar(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}

final favoritosProvider = NotifierProvider<FavoritosNotifier, Set<String>>(
  FavoritosNotifier.new,
);

/// Prestaciones seleccionadas en el cotizador (se conservan al navegar).
class CotizacionNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => [];

  void alternar(String id) => state = state.contains(id)
      ? state.where((e) => e != id).toList()
      : [...state, id];
  void quitar(String id) => state = state.where((e) => e != id).toList();
  void limpiar() => state = [];
}

final cotizacionProvider = NotifierProvider<CotizacionNotifier, List<String>>(
  CotizacionNotifier.new,
);

class DescargasNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => [];
  void agregar(String nombre) =>
      state = state.contains(nombre) ? state : [nombre, ...state];
}

final descargasProvider = NotifierProvider<DescargasNotifier, List<String>>(
  DescargasNotifier.new,
);
