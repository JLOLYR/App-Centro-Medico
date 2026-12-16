import 'dart:typed_data';

import '../config.dart';
import 'backend_supabase.dart';
import 'demo_data.dart';
import 'models.dart';

/// Archivo adjunto (orden médica) que el paciente sube al agendar.
class Adjunto {
  const Adjunto(this.nombre, this.bytes);
  final String nombre;
  final Uint8List bytes;
}

/// Error con un mensaje listo para mostrar al paciente.
class ErrorBackend implements Exception {
  const ErrorBackend(this.mensaje);
  final String mensaje;
  @override
  String toString() => mensaje;
}

/// Contrato entre la app y el servidor. Hay dos implementaciones:
/// [BackendDemo] (datos locales) y [BackendSupabase] (servidor real).
abstract class Backend {
  bool get esDemo;

  // Sesión
  Future<Persona?> sesionActual();

  /// Ingresa con RUT y clave. Devuelve la ficha, o `null` si la cuenta
  /// existe pero aún no está vinculada a una ficha (completar registro).
  Future<Persona?> ingresar(String rut, String clave);

  /// Crea la cuenta (o reutiliza una ya creada con la misma clave) y la
  /// vincula con la ficha del centro.
  Future<Persona> crearCuenta({
    required String rut,
    required String nombre,
    required String telefono,
    required String clave,
    required bool consiento,
  });
  Future<void> cerrarSesion();
  Future<void> actualizarPerfil(Persona p);

  // Familia
  Future<List<Persona>> familia();
  Future<Persona> agregarFamiliar(String rut, String nombre, String parentesco);
  Future<void> eliminarFamiliar(String id);

  // Agenda
  Future<List<Cita>> citas();
  Future<List<DateTime>> agenda(String profesionalId, DateTime desde, int dias);
  Future<Cita> reservar({
    required String pacienteId,
    required Prestacion prestacion,
    required Profesional profesional,
    required DateTime inicio,
    required Modalidad modalidad,
    Adjunto? orden,
  });
  Future<void> anular(String citaId);

  // Resultados
  Future<List<Informe>> informes();
  Future<List<Receta>> recetas();
  Future<List<Notificacion>> notificaciones();
  Future<void> marcarLeidas();

  /// Enlace temporal (pocos minutos) para abrir un PDF privado.
  Future<Uri?> enlaceDocumento(String path, {String tabla, String id});
}

Backend crearBackend() => modoDemo ? BackendDemo() : BackendSupabase();

/// Implementación local para la demostración y las pruebas.
class BackendDemo implements Backend {
  @override
  bool get esDemo => true;

  @override
  Future<Persona?> sesionActual() async => null;
  @override
  Future<Persona?> ingresar(String rut, String clave) async => titularDemo;
  @override
  Future<Persona> crearCuenta({
    required String rut,
    required String nombre,
    required String telefono,
    required String clave,
    required bool consiento,
  }) async => titularDemo;
  @override
  Future<void> cerrarSesion() async {}
  @override
  Future<void> actualizarPerfil(Persona p) async {}

  @override
  Future<List<Persona>> familia() async => List.of(familiaDemo);
  @override
  Future<Persona> agregarFamiliar(
    String rut,
    String nombre,
    String parentesco,
  ) async => Persona(
    id: 'f${DateTime.now().microsecondsSinceEpoch}',
    nombre: nombre,
    rut: rut,
    parentesco: parentesco,
  );
  @override
  Future<void> eliminarFamiliar(String id) async {}

  @override
  Future<List<Cita>> citas() async => citasDemo();
  @override
  Future<List<DateTime>> agenda(
    String profesionalId,
    DateTime desde,
    int dias,
  ) async => [
    for (var i = 0; i < dias; i++)
      ...horasDisponibles(
        profesionalId,
        DateTime(desde.year, desde.month, desde.day + i),
      ),
  ];
  @override
  Future<Cita> reservar({
    required String pacienteId,
    required Prestacion prestacion,
    required Profesional profesional,
    required DateTime inicio,
    required Modalidad modalidad,
    Adjunto? orden,
  }) async => Cita(
    id: 'c${DateTime.now().microsecondsSinceEpoch}',
    pacienteId: pacienteId,
    prestacion: prestacion,
    profesional: profesional,
    fecha: inicio,
    modalidad: modalidad,
    estado: EstadoCita.programada,
    ordenAdjunta: orden != null,
  );
  @override
  Future<void> anular(String citaId) async {}

  @override
  Future<List<Informe>> informes() async => informesDemo();
  @override
  Future<List<Receta>> recetas() async => recetasDemo();
  @override
  Future<List<Notificacion>> notificaciones() async => notificacionesDemo();
  @override
  Future<void> marcarLeidas() async {}
  @override
  Future<Uri?> enlaceDocumento(
    String path, {
    String tabla = '',
    String id = '',
  }) async => null;
}

/// Valida y normaliza un RUT chileno a «12345678-5». Devuelve `null` si
/// el formato o el dígito verificador no son válidos.
String? normalizarRut(String entrada) {
  final l = entrada.toUpperCase().replaceAll(RegExp(r'[^0-9K]'), '');
  if (l.length < 2) return null;
  final cuerpo = l.substring(0, l.length - 1).replaceFirst(RegExp(r'^0+'), '');
  final dv = l[l.length - 1];
  if (cuerpo.isEmpty || !RegExp(r'^\d+$').hasMatch(cuerpo)) return null;
  var suma = 0, factor = 2;
  for (var i = cuerpo.length - 1; i >= 0; i--) {
    suma += int.parse(cuerpo[i]) * factor;
    factor = factor == 7 ? 2 : factor + 1;
  }
  final r = 11 - suma % 11;
  final esperado = r == 11 ? '0' : (r == 10 ? 'K' : '$r');
  return dv == esperado ? '$cuerpo-$dv' : null;
}
