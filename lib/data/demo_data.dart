/// Datos del prototipo. Centro, especialidades, prestaciones y profesionales
/// provienen del sitio https://centromedicoekos.cl/. Los precios, las horas
/// disponibles, el paciente, sus citas e informes son ficticios (demostración).
library;

import 'models.dart';

const String nombreCentro = 'Centro Médico Ekos';
const String direccionCentro =
    'Francisco Pleiteado 712, Oficina 200, Piso 2, Padre Las Casas';
const String referenciaCentro =
    'A pasos de la Biblioteca Municipal Pablo Neruda. Estacionamiento gratuito.';
const String telefonoCentro = '+56 9 9122 4210';
const String horarioAtencion = 'Lunes a viernes de 10:00 a 18:00 hrs';
const String horarioContacto =
    'WhatsApp y llamadas: lunes a viernes de 08:30 a 19:30 hrs';
const String instagramCentro = '@centromedicoekos';

const List<String> isapres = [
  'Banmédica',
  'Colmena',
  'Consalud',
  'Cruz Blanca',
  'Esencial',
  'Nueva Masvida',
  'Vida Tres',
];

const _ayuno =
    'Ayuno de 6 horas. Puede beber agua en poca cantidad. No fumar ni mascar chicle.';
const _vejigaLlena =
    'Beba 1 litro de agua una hora antes del examen y no orine hasta terminarlo (vejiga llena).';
const _sinPrep = 'No requiere preparación especial.';

const List<Prestacion> prestaciones = [
  // Ecografías (médico radiólogo)
  Prestacion(
    id: 'eco-mam',
    nombre: 'Ecografía mamaria',
    area: Area.ecografia,
    precioParticular: 35000,
    requiereOrden: true,
    preparacion: 'No aplique cremas, talco ni desodorante en la zona. Traiga mamografías y ecografías previas.',
  ),
  Prestacion(
    id: 'eco-abd',
    nombre: 'Ecografía abdominal',
    area: Area.ecografia,
    precioParticular: 35000,
    requiereOrden: true,
    preparacion: _ayuno,
  ),
  Prestacion(
    id: 'eco-cerv',
    nombre: 'Ecografía cervical',
    area: Area.ecografia,
    precioParticular: 32000,
    requiereOrden: true,
    preparacion: _sinPrep,
  ),
  Prestacion(
    id: 'eco-tiro',
    nombre: 'Ecografía tiroidea',
    area: Area.ecografia,
    precioParticular: 32000,
    requiereOrden: true,
    preparacion: _sinPrep,
  ),
  Prestacion(
    id: 'eco-me',
    nombre: 'Ecografía músculo esquelética',
    area: Area.ecografia,
    precioParticular: 35000,
    requiereOrden: true,
    preparacion: 'No requiere preparación. Use ropa que permita descubrir la zona a examinar.',
  ),
  Prestacion(
    id: 'eco-pelv',
    nombre: 'Ecografía pelviana',
    area: Area.ecografia,
    precioParticular: 32000,
    requiereOrden: true,
    preparacion: _vejigaLlena,
  ),
  Prestacion(
    id: 'eco-prost',
    nombre: 'Ecografía prostática',
    area: Area.ecografia,
    precioParticular: 32000,
    requiereOrden: true,
    preparacion: _vejigaLlena,
  ),
  Prestacion(
    id: 'eco-test',
    nombre: 'Ecografía testicular',
    area: Area.ecografia,
    precioParticular: 32000,
    requiereOrden: true,
    preparacion: _sinPrep,
  ),
  Prestacion(
    id: 'eco-carot',
    nombre: 'Ecografía doppler carotídea',
    area: Area.ecografia,
    precioParticular: 45000,
    requiereOrden: true,
    preparacion: _sinPrep,
  ),
  Prestacion(
    id: 'eco-ext',
    nombre: 'Ecografía doppler de extremidades (venoso y arterial)',
    area: Area.ecografia,
    precioParticular: 50000,
    requiereOrden: true,
    preparacion: 'No requiere preparación. Use ropa holgada.',
  ),
  // Medicina general
  Prestacion(
    id: 'mg-consulta',
    nombre: 'Consulta de medicina general',
    area: Area.medicinaGeneral,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'mg-cronicas',
    nombre: 'Control de enfermedades crónicas',
    area: Area.medicinaGeneral,
    precioParticular: 25000,
    preparacion:
        'Traiga sus exámenes recientes y la lista de medicamentos que usa.',
  ),
  Prestacion(
    id: 'mg-peso',
    nombre: 'Tratamiento y control de peso',
    area: Area.medicinaGeneral,
    precioParticular: 25000,
  ),
  // Matrona
  Prestacion(
    id: 'mat-gine',
    nombre: 'Examen ginecológico',
    area: Area.matrona,
    precioParticular: 20000,
  ),
  Prestacion(
    id: 'mat-emb',
    nombre: 'Examen y control de embarazo',
    area: Area.matrona,
    precioParticular: 20000,
    preparacion: 'Traiga su carné de control prenatal y exámenes previos.',
  ),
  Prestacion(
    id: 'mat-doppler',
    nombre: 'Doppler de latidos fetales',
    area: Area.matrona,
    precioParticular: 15000,
  ),
  Prestacion(
    id: 'mat-eco-go',
    nombre: 'Ecotomografía ginecológica y obstétrica',
    area: Area.matrona,
    precioParticular: 30000,
  ),
  Prestacion(
    id: 'mat-eco-tv',
    nombre: 'Ecotomografía transvaginal',
    area: Area.matrona,
    precioParticular: 30000,
    preparacion: 'Asista con la vejiga vacía.',
  ),
  Prestacion(
    id: 'mat-pap',
    nombre: 'Examen de Papanicolaou (PAP)',
    area: Area.matrona,
    precioParticular: 15000,
    preparacion: 'No debe estar menstruando. Evite relaciones sexuales, duchas vaginales y óvulos 48 horas antes.',
  ),
  Prestacion(
    id: 'mat-flujo',
    nombre: 'Cultivo de flujo vaginal',
    area: Area.matrona,
    precioParticular: 18000,
    preparacion:
        'Evite relaciones sexuales, duchas vaginales y óvulos 48 horas antes.',
  ),
  Prestacion(
    id: 'mat-ets',
    nombre: 'Exámenes de ETS',
    area: Area.matrona,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'mat-vph',
    nombre: 'Examen de virus papiloma humano (VPH)',
    area: Area.matrona,
    precioParticular: 30000,
  ),
  Prestacion(
    id: 'mat-anti',
    nombre: 'Control de métodos anticonceptivos',
    area: Area.matrona,
    precioParticular: 18000,
  ),
  // Kinesiología
  Prestacion(
    id: 'kine-me',
    nombre: 'Rehabilitación músculo esquelética',
    area: Area.kinesiologia,
    precioParticular: 18000,
    preparacion: 'Use ropa deportiva y traiga sus exámenes de imagen.',
  ),
  Prestacion(
    id: 'kine-resp',
    nombre: 'Rehabilitación respiratoria',
    area: Area.kinesiologia,
    precioParticular: 18000,
  ),
  Prestacion(
    id: 'kine-lesion',
    nombre: 'Lesiones musculoesqueléticas de extremidades',
    area: Area.kinesiologia,
    precioParticular: 18000,
    preparacion: 'Use ropa deportiva.',
  ),
  Prestacion(
    id: 'kine-dolor',
    nombre: 'Dolor articular',
    area: Area.kinesiologia,
    precioParticular: 18000,
    preparacion: 'Use ropa deportiva.',
  ),
  Prestacion(
    id: 'kine-asma',
    nombre: 'Kinesiterapia en asma',
    area: Area.kinesiologia,
    precioParticular: 18000,
  ),
  // Fonoaudiología
  Prestacion(
    id: 'fono-lenguaje',
    nombre: 'Trastornos del lenguaje y habla',
    area: Area.fonoaudiologia,
    precioParticular: 22000,
  ),
  Prestacion(
    id: 'fono-infantil',
    nombre: 'Fonoaudiología infantil',
    area: Area.fonoaudiologia,
    precioParticular: 22000,
  ),
  Prestacion(
    id: 'fono-estim',
    nombre: 'Estimulación temprana',
    area: Area.fonoaudiologia,
    precioParticular: 22000,
  ),
  // Psicología
  Prestacion(
    id: 'psi-ansiedad',
    nombre: 'Atención psicológica: ansiedad y estrés',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'psi-animo',
    nombre: 'Atención psicológica: sintomatología depresiva',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'psi-duelo',
    nombre: 'Acompañamiento en duelos',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'psi-autoestima',
    nombre: 'Problemas de autoestima',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'psi-demencia',
    nombre: 'Orientación en demencias',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'psi-vif',
    nombre: 'Violencia intrafamiliar',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  Prestacion(
    id: 'psi-habitos',
    nombre: 'Incorporación de estilo de vida saludable',
    area: Area.psicologia,
    precioParticular: 25000,
  ),
  // Podología
  Prestacion(
    id: 'pod-oni',
    nombre: 'Onicotomía (corte de uñas)',
    area: Area.podologia,
    precioParticular: 15000,
  ),
  Prestacion(
    id: 'pod-encarnada',
    nombre: 'Onicocriptosis (uña encarnada)',
    area: Area.podologia,
    precioParticular: 20000,
  ),
  Prestacion(
    id: 'pod-surcos',
    nombre: 'Limpieza de surcos periungueales',
    area: Area.podologia,
    precioParticular: 12000,
  ),
  Prestacion(
    id: 'pod-callos',
    nombre: 'Resecado, pulido e hidratación (callosidades)',
    area: Area.podologia,
    precioParticular: 15000,
  ),
  Prestacion(
    id: 'pod-distrofia',
    nombre: 'Desbastado y pulido de onicodistrofia',
    area: Area.podologia,
    precioParticular: 15000,
  ),
  Prestacion(
    id: 'pod-orto',
    nombre: 'Ortonixia y reconstrucción ungueal',
    area: Area.podologia,
  ),
  // Masoterapia
  Prestacion(
    id: 'maso-descontr',
    nombre: 'Masaje descontracturante',
    area: Area.masoterapia,
    precioParticular: 20000,
  ),
  Prestacion(
    id: 'maso-relaj',
    nombre: 'Masaje relajante',
    area: Area.masoterapia,
    precioParticular: 20000,
  ),
  Prestacion(
    id: 'maso-mixto',
    nombre: 'Masaje mixto',
    area: Area.masoterapia,
    precioParticular: 22000,
  ),
  Prestacion(
    id: 'maso-express',
    nombre: 'Masaje express',
    area: Area.masoterapia,
    precioParticular: 12000,
  ),
];

Prestacion prestacionPorId(String id) =>
    prestaciones.firstWhere((p) => p.id == id);

const List<Profesional> profesionales = [
  Profesional(
    id: 'p1',
    nombre: 'Helmuth Riedel Stolzenbach',
    especialidad: 'Médico radiólogo',
    areas: {Area.ecografia},
    foto: 'assets/images/profesionales/radiologo.jpg',
  ),
  Profesional(
    id: 'p2',
    nombre: 'José Luis Consuegra',
    especialidad: 'Médico general',
    areas: {Area.medicinaGeneral},
    foto: 'assets/images/profesionales/medico_general.jpg',
  ),
  Profesional(
    id: 'p3',
    nombre: 'Esther Manríquez',
    especialidad: 'Matrona',
    areas: {Area.matrona},
    foto: 'assets/images/profesionales/matrona.jpg',
  ),
  Profesional(
    id: 'p4',
    nombre: 'María José Piutrin',
    especialidad: 'Kinesióloga',
    areas: {Area.kinesiologia},
    foto: 'assets/images/profesionales/kinesiologa.jpg',
  ),
  Profesional(
    id: 'p5',
    nombre: 'Nicole Padilla Amigo',
    especialidad: 'Fonoaudióloga',
    areas: {Area.fonoaudiologia},
    foto: 'assets/images/profesionales/fonoaudiologa.jpg',
  ),
  Profesional(
    id: 'p6',
    nombre: 'Tatiana López Durán',
    especialidad: 'Psicóloga',
    areas: {Area.psicologia},
    foto: 'assets/images/profesionales/psicologa.jpg',
  ),
  Profesional(
    id: 'p7',
    nombre: 'Pamela Pincheira',
    especialidad: 'Podóloga',
    areas: {Area.podologia},
  ),
  Profesional(
    id: 'p8',
    nombre: 'Marisela Olivera Gerlach',
    especialidad: 'Masoterapeuta',
    areas: {Area.masoterapia},
    foto: 'assets/images/profesionales/masoterapeuta.jpg',
  ),
];

Profesional profesionalPorId(String id) =>
    profesionales.firstWhere((p) => p.id == id);

const Persona titularDemo = Persona(
  id: 'u1',
  nombre: 'Camila Fuentes Araya',
  rut: '12.345.678-5',
  parentesco: 'Titular',
  correo: 'camila.fuentes@ejemplo.cl',
  telefono: '+56 9 1234 5678',
  prevision: 'Fonasa',
);

const List<Persona> familiaDemo = [
  Persona(
    id: 'u2',
    nombre: 'Tomás Fuentes Araya',
    rut: '23.456.789-0',
    parentesco: 'Hijo',
  ),
  Persona(
    id: 'u3',
    nombre: 'Rosa Araya Gutiérrez',
    rut: '6.543.210-K',
    parentesco: 'Madre',
  ),
];

const List<Preventivo> preventivosDemo = [
  Preventivo(
    titulo: 'Examen de Papanicolaou (PAP)',
    detalle: 'Recomendado cada 3 años en mujeres de 25 a 64 años.',
    prestacionId: 'mat-pap',
  ),
  Preventivo(
    titulo: 'Ecografía mamaria',
    detalle: 'Complementa la mamografía en la detección precoz del cáncer de mama, según indicación médica.',
    prestacionId: 'eco-mam',
  ),
  Preventivo(
    titulo: 'Control médico preventivo',
    detalle: 'Un control anual permite detectar a tiempo hipertensión, diabetes y otras enfermedades crónicas.',
    prestacionId: 'mg-consulta',
  ),
];

/// Factor de copago estimado (solo referencial). Las áreas que no aceptan
/// previsión se cobran siempre a valor particular.
({double min, double max}) factorCopago(String prevision, Area area) {
  if (prevision == 'Particular' || !area.aceptaPrevision) {
    return (min: 1.0, max: 1.0);
  }
  if (prevision == 'Fonasa') return (min: 0.3, max: 0.5);
  return (min: 0.3, max: 0.7); // Isapres
}

/// Genera horas disponibles deterministas para un profesional en una fecha
/// (lunes a viernes, de 10:00 a 18:00, como indica el sitio).
List<DateTime> horasDisponibles(String profesionalId, DateTime dia) {
  if (dia.weekday == DateTime.saturday || dia.weekday == DateTime.sunday) {
    return [];
  }
  final semilla = profesionalId.hashCode ^ (dia.day * 31 + dia.month);
  final horas = <DateTime>[];
  for (var h = 10; h < 18; h++) {
    for (final m in const [0, 30]) {
      if ((semilla + h * 7 + m) % 3 != 0) {
        horas.add(DateTime(dia.year, dia.month, dia.day, h, m));
      }
    }
  }
  return horas;
}

// ---------------------------------------------------------------------------
// Historial ficticio del paciente de demostración.
// ---------------------------------------------------------------------------

List<Cita> citasDemo() {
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

List<Informe> informesDemo() {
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
}

List<Notificacion> notificacionesDemo() {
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

List<Receta> recetasDemo() {
  final hoy = DateTime.now();
  return [
    Receta(
      id: 'r1',
      pacienteId: 'u1',
      profesional: 'José Luis Consuegra',
      fecha: DateTime(hoy.year, hoy.month, hoy.day - 3),
      indicaciones:
          'Paracetamol 500 mg: 1 comprimido cada 8 horas por 5 días si presenta dolor.\n'
          'Reposo relativo y abundante hidratación.',
      folioMinsal: 'DEMO-0000123',
      vigenteHasta: DateTime(hoy.year, hoy.month, hoy.day + 27),
    ),
    Receta(
      id: 'r2',
      pacienteId: 'u2',
      profesional: 'José Luis Consuegra',
      fecha: DateTime(hoy.year, hoy.month - 2, hoy.day),
      indicaciones: 'Loratadina 10 mg: 1 comprimido al día por 10 días.',
      vigenteHasta: DateTime(hoy.year, hoy.month - 1, hoy.day),
    ),
  ];
}
