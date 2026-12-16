import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'demo_data.dart';
import 'models.dart';

/// Estado de sesión: `null` cuando no hay usuario autenticado.
class SesionNotifier extends Notifier<Persona?> {
  @override
  Persona? build() => null;

  void iniciar() => state = titularDemo;
  void cerrar() => state = null;
  void actualizar(Persona p) => state = p;
}

final sesionProvider = NotifierProvider<SesionNotifier, Persona?>(
  SesionNotifier.new,
);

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
  List<Persona> build() => List.of(familiaDemo);

  void agregar(Persona p) => state = [...state, p];
  void eliminar(String id) => state = state.where((p) => p.id != id).toList();
}

final familiaProvider = NotifierProvider<FamiliaNotifier, List<Persona>>(
  FamiliaNotifier.new,
);

class CitasNotifier extends Notifier<List<Cita>> {
  @override
  List<Cita> build() {
    final hoy = DateTime.now();
    DateTime hace(int dias, int h, int m) =>
        DateTime(hoy.year, hoy.month, hoy.day - dias, h, m);
    return [
      Cita(
        id: 'c1',
        pacienteId: 'u1',
        prestacion: prestacionPorId('eco-me'),
        profesional: profesionalPorId('p1'),
        fecha: hace(7, 14, 30),
        modalidad: Modalidad.presencial,
        estado: EstadoCita.atendida,
        sala: 'Box de ecografía',
        ordenAdjunta: true,
      ),
      Cita(
        id: 'c2',
        pacienteId: 'u1',
        prestacion: prestacionPorId('eco-abd'),
        profesional: profesionalPorId('p1'),
        fecha: hace(54, 10, 30),
        modalidad: Modalidad.presencial,
        estado: EstadoCita.atendida,
        sala: 'Box de ecografía',
        ordenAdjunta: true,
      ),
      Cita(
        id: 'c3',
        pacienteId: 'u1',
        prestacion: prestacionPorId('mat-pap'),
        profesional: profesionalPorId('p3'),
        fecha: hace(110, 16, 0),
        modalidad: Modalidad.presencial,
        estado: EstadoCita.atendida,
        sala: 'Box 2',
      ),
      Cita(
        id: 'c4',
        pacienteId: 'u1',
        prestacion: prestacionPorId('mg-consulta'),
        profesional: profesionalPorId('p2'),
        fecha: hace(20, 12, 30),
        modalidad: Modalidad.presencial,
        estado: EstadoCita.anulada,
      ),
      Cita(
        id: 'c5',
        pacienteId: 'u2',
        prestacion: prestacionPorId('fono-lenguaje'),
        profesional: profesionalPorId('p5'),
        fecha: hace(150, 15, 30),
        modalidad: Modalidad.presencial,
        estado: EstadoCita.atendida,
        sala: 'Box 3',
      ),
    ];
  }

  void agendar(Cita c) => state = [...state, c];

  void anular(String id) => state = [
    for (final c in state)
      if (c.id == id) c.copyWith(estado: EstadoCita.anulada) else c,
  ];
}

final citasProvider = NotifierProvider<CitasNotifier, List<Cita>>(
  CitasNotifier.new,
);

final informesProvider = Provider<List<Informe>>((ref) {
  final hoy = DateTime.now();
  return [
    Informe(
      id: 'i1',
      pacienteId: 'u1',
      examen: 'Ecografía músculo esquelética de hombro derecho',
      fecha: DateTime(hoy.year, hoy.month, hoy.day - 7),
      medicoInformante: 'Helmuth Riedel Stolzenbach',
      hallazgos:
          'Tendones del manguito rotador de espesor y ecoestructura conservados. '
          'No se observan roturas ni colecciones. Bursa subacromio-subdeltoidea sin distensión.',
      impresion: 'Ecografía de hombro derecho sin alteraciones significativas.',
      numeroImagenes: 8,
    ),
    Informe(
      id: 'i2',
      pacienteId: 'u1',
      examen: 'Ecografía abdominal',
      fecha: DateTime(hoy.year, hoy.month, hoy.day - 54),
      medicoInformante: 'Helmuth Riedel Stolzenbach',
      hallazgos:
          'Hígado de tamaño normal y ecogenicidad conservada. Vesícula biliar de paredes finas, '
          'sin cálculos. Páncreas, bazo y riñones sin alteraciones.',
      impresion: 'Ecografía abdominal sin hallazgos patológicos.',
      numeroImagenes: 12,
    ),
    Informe(
      id: 'i3',
      pacienteId: 'u1',
      examen: 'Ecografía tiroidea',
      fecha: DateTime(hoy.year, hoy.month, hoy.day - 1),
      medicoInformante: 'Helmuth Riedel Stolzenbach',
      hallazgos: '',
      impresion: '',
      disponible: false,
      numeroImagenes: 1,
    ),
  ];
});

class NotificacionesNotifier extends Notifier<List<Notificacion>> {
  @override
  List<Notificacion> build() {
    final hoy = DateTime.now();
    return [
      Notificacion(
        id: 'n1',
        titulo: 'Su informe está disponible',
        mensaje: 'El informe de su ecografía de hombro ya puede descargarse en «Mis exámenes».',
        fecha: DateTime(hoy.year, hoy.month, hoy.day - 6, 9, 10),
      ),
      Notificacion(
        id: 'n2',
        titulo: 'Diríjase al box de ecografía',
        mensaje: '¡Ya puede ingresar a su examen! Diríjase al box de ecografía, piso 2.',
        fecha: DateTime(hoy.year, hoy.month, hoy.day - 7, 14, 18),
        leida: true,
      ),
      Notificacion(
        id: 'n3',
        titulo: 'Recordatorio de cita',
        mensaje: 'Mañana tiene agendada una ecografía músculo esquelética a las 14:30 hrs.',
        fecha: DateTime(hoy.year, hoy.month, hoy.day - 8, 10, 0),
        leida: true,
      ),
    ];
  }

  void agregar(Notificacion n) => state = [n, ...state];
  void marcarTodasLeidas() => state = [for (final n in state) n.marcarLeida()];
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
