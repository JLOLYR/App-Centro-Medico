/// Modelos de datos del prototipo. En la versión final se obtendrán del backend.
library;

enum Area {
  ecografia,
  medicinaGeneral,
  matrona,
  kinesiologia,
  fonoaudiologia,
  psicologia,
  podologia,
  masoterapia,
}

extension AreaInfo on Area {
  String get nombre => switch (this) {
    Area.ecografia => 'Ecografías',
    Area.medicinaGeneral => 'Medicina General',
    Area.matrona => 'Matrona',
    Area.kinesiologia => 'Kinesiología',
    Area.fonoaudiologia => 'Fonoaudiología',
    Area.psicologia => 'Psicología',
    Area.podologia => 'Podología',
    Area.masoterapia => 'Masoterapia',
  };

  String get descripcion => switch (this) {
    Area.ecografia => 'Ecografías y doppler realizados por médico radiólogo',
    Area.medicinaGeneral =>
      'Consulta general, enfermedades crónicas y control de peso',
    Area.matrona => 'Control ginecológico, embarazo, PAP y anticoncepción',
    Area.kinesiologia => 'Rehabilitación musculoesquelética y respiratoria',
    Area.fonoaudiologia => 'Lenguaje, habla y estimulación temprana',
    Area.psicologia => 'Atención juvenil y de adultos',
    Area.podologia => 'Cuidado de uñas y pies',
    Area.masoterapia => 'Masajes descontracturantes y relajantes',
  };

  /// Según el sitio del centro, solo estas áreas atienden con Fonasa o Isapre.
  bool get aceptaPrevision =>
      this == Area.medicinaGeneral || this == Area.fonoaudiologia;

  /// Imagen de la especialidad (fotos del sitio del centro).
  String get imagen => 'assets/images/servicios/$name.jpg';
}

enum Modalidad { presencial, videollamada }

enum EstadoCita { programada, atendida, anulada }

class Prestacion {
  const Prestacion({
    required this.id,
    required this.nombre,
    required this.area,
    this.categoria,
    this.precioParticular,
    this.preparacion,
    this.requiereOrden = false,
    this.permiteVideollamada = false,
  });

  final String id;
  final String nombre;
  final Area area;

  /// Subgrupo dentro del área (por ejemplo, «Radiografía» o «Ecografía»).
  final String? categoria;

  /// Valor particular de referencia en pesos. `null` si no hay precio publicado.
  final int? precioParticular;

  /// Instrucciones de preparación que se muestran al agendar.
  final String? preparacion;
  final bool requiereOrden;
  final bool permiteVideollamada;
}

class Profesional {
  const Profesional({
    required this.id,
    required this.nombre,
    required this.especialidad,
    required this.areas,
    this.foto,
  });

  final String id;
  final String nombre;
  final String especialidad;
  final Set<Area> areas;

  /// Ruta de la foto en assets, si existe.
  final String? foto;

  String get iniciales {
    final partes = nombre
        .split(' ')
        .where((p) => p.isNotEmpty && !p.endsWith('.'))
        .toList();
    return partes.take(2).map((p) => p[0]).join();
  }
}

class Persona {
  const Persona({
    required this.id,
    required this.nombre,
    required this.rut,
    required this.parentesco,
    this.correo,
    this.telefono,
    this.prevision,
  });

  final String id;
  final String nombre;
  final String rut;
  final String parentesco;
  final String? correo;
  final String? telefono;
  final String? prevision;

  String get primerNombre => nombre.split(' ').first;
  String get inicial => nombre.isEmpty ? '?' : nombre[0];

  Persona copyWith({String? correo, String? telefono, String? prevision}) =>
      Persona(
        id: id,
        nombre: nombre,
        rut: rut,
        parentesco: parentesco,
        correo: correo ?? this.correo,
        telefono: telefono ?? this.telefono,
        prevision: prevision ?? this.prevision,
      );
}

class Cita {
  const Cita({
    required this.id,
    required this.pacienteId,
    required this.prestacion,
    required this.profesional,
    required this.fecha,
    required this.modalidad,
    required this.estado,
    this.sala,
    this.ordenAdjunta = false,
  });

  final String id;
  final String pacienteId;
  final Prestacion prestacion;
  final Profesional profesional;
  final DateTime fecha;
  final Modalidad modalidad;
  final EstadoCita estado;
  final String? sala;
  final bool ordenAdjunta;

  Cita copyWith({EstadoCita? estado}) => Cita(
    id: id,
    pacienteId: pacienteId,
    prestacion: prestacion,
    profesional: profesional,
    fecha: fecha,
    modalidad: modalidad,
    estado: estado ?? this.estado,
    sala: sala,
    ordenAdjunta: ordenAdjunta,
  );
}

class Informe {
  const Informe({
    required this.id,
    required this.pacienteId,
    required this.examen,
    required this.fecha,
    required this.medicoInformante,
    required this.hallazgos,
    required this.impresion,
    this.disponible = true,
    this.numeroImagenes = 0,
    this.archivoPath,
  });

  final String id;
  final String pacienteId;
  final String examen;
  final DateTime fecha;
  final String medicoInformante;
  final String hallazgos;
  final String impresion;

  /// `false` mientras el informe está en proceso.
  final bool disponible;
  final int numeroImagenes;

  /// Ruta del PDF en el almacenamiento privado (solo con backend real).
  final String? archivoPath;
}

/// Receta enviada por un profesional del centro.
class Receta {
  const Receta({
    required this.id,
    required this.pacienteId,
    required this.profesional,
    required this.fecha,
    required this.indicaciones,
    this.folioMinsal,
    this.archivoPath,
    this.vigenteHasta,
  });

  final String id;
  final String pacienteId;
  final String profesional;
  final DateTime fecha;
  final String indicaciones;

  /// Folio del Sistema Nacional de Receta Electrónica, si se emitió allí.
  final String? folioMinsal;

  /// Ruta del PDF firmado en el almacenamiento privado.
  final String? archivoPath;
  final DateTime? vigenteHasta;

  bool get vigente =>
      vigenteHasta == null || !vigenteHasta!.isBefore(DateTime.now());
}

class Notificacion {
  const Notificacion({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.fecha,
    this.leida = false,
  });

  final String id;
  final String titulo;
  final String mensaje;
  final DateTime fecha;
  final bool leida;

  Notificacion marcarLeida() => Notificacion(
    id: id,
    titulo: titulo,
    mensaje: mensaje,
    fecha: fecha,
    leida: true,
  );
}

class Preventivo {
  const Preventivo({
    required this.titulo,
    required this.detalle,
    required this.prestacionId,
  });

  final String titulo;
  final String detalle;
  final String prestacionId;
}
