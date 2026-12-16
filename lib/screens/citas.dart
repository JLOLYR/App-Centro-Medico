import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/demo_data.dart';
import '../data/models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/comunes.dart';

class CitasScreen extends ConsumerStatefulWidget {
  const CitasScreen({super.key});

  @override
  ConsumerState<CitasScreen> createState() => _CitasScreenState();
}

class _CitasScreenState extends ConsumerState<CitasScreen> {
  EstadoCita _filtro = EstadoCita.programada;

  @override
  Widget build(BuildContext context) {
    final citas =
        ref.watch(citasProvider).where((c) => c.estado == _filtro).toList()
          ..sort(
            (a, b) => _filtro == EstadoCita.programada
                ? a.fecha.compareTo(b.fecha)
                : b.fecha.compareTo(a.fecha),
          );
    final porDia = <DateTime, List<Cita>>{};
    for (final c in citas) {
      porDia
          .putIfAbsent(
            DateTime(c.fecha.year, c.fecha.month, c.fecha.day),
            () => [],
          )
          .add(c);
    }

    return Scaffold(
      appBar: barraSuperior(context, mostrarAtras: false),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla('Mis citas'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (final e in EstadoCita.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(_nombreFiltro(e)),
                      selected: _filtro == e,
                      showCheckmark: false,
                      selectedColor: AppColors.primario,
                      labelStyle: TextStyle(
                        color: _filtro == e ? Colors.white : AppColors.texto,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) => setState(() => _filtro = e),
                    ),
                  ),
              ],
            ),
          ),
          if (citas.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 60),
              child: EstadoVacio(
                titulo:
                    'No tiene citas ${_nombreFiltro(_filtro).toLowerCase()}',
                mensaje: _filtro == EstadoCita.programada
                    ? 'Cuando agende una, la verá aquí.'
                    : 'Aquí aparecerá su historial.',
                icono: Icons.event_available_outlined,
                accion: _filtro == EstadoCita.programada
                    ? SizedBox(
                        width: 240,
                        child: FilledButton(
                          onPressed: () => context.push('/reservar'),
                          child: const Text('Agendar una cita'),
                        ),
                      )
                    : null,
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Text(
                'Tiene ${citas.length} ${citas.length == 1 ? 'cita' : 'citas'}',
                style: const TextStyle(color: AppColors.textoSecundario),
              ),
            ),
            for (final dia in porDia.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      fechaLarga(dia.key),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              for (final c in dia.value) TarjetaCita(cita: c),
            ],
          ],
        ],
      ),
    );
  }

  String _nombreFiltro(EstadoCita e) => switch (e) {
    EstadoCita.programada => 'Programadas',
    EstadoCita.atendida => 'Atendidas',
    EstadoCita.anulada => 'Anuladas',
  };
}

class TarjetaCita extends ConsumerWidget {
  const TarjetaCita({super.key, required this.cita});
  final Cita cita;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titular = ref.watch(sesionProvider)!;
    final familiar = ref
        .watch(familiaProvider)
        .where((p) => p.id == cita.pacienteId)
        .firstOrNull;
    return Container(
      margin: const EdgeInsets.fromLTRB(44, 0, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/citas/${cita.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    cita.modalidad == Modalidad.presencial
                        ? Icons.place_outlined
                        : Icons.videocam_outlined,
                    size: 20,
                    color: AppColors.textoSecundario,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    cita.modalidad == Modalidad.presencial
                        ? 'Presencial'
                        : 'Videollamada',
                    style: const TextStyle(color: AppColors.textoSecundario),
                  ),
                  const Spacer(),
                  Text(
                    hora(cita.fecha),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textoSecundario,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                cita.prestacion.nombre,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                cita.profesional.nombre,
                style: const TextStyle(color: AppColors.textoSecundario),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  EtiquetaEstado(cita.estado),
                  if (cita.pacienteId != titular.id && familiar != null)
                    Etiqueta(
                      familiar.primerNombre,
                      icono: Icons.person_outline,
                      color: AppColors.acento,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EtiquetaEstado extends StatelessWidget {
  const EtiquetaEstado(this.estado, {super.key});
  final EstadoCita estado;

  @override
  Widget build(BuildContext context) => switch (estado) {
    EstadoCita.programada => const Etiqueta(
      'Programada',
      color: AppColors.primario,
      icono: Icons.schedule,
    ),
    EstadoCita.atendida => const Etiqueta(
      'Atendida',
      color: AppColors.exito,
      icono: Icons.check,
    ),
    EstadoCita.anulada => const Etiqueta(
      'Anulada',
      color: AppColors.error,
      icono: Icons.close,
    ),
  };
}

class DetalleCitaScreen extends ConsumerWidget {
  const DetalleCitaScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cita = ref.watch(citasProvider).where((c) => c.id == id).firstOrNull;
    if (cita == null) {
      return Scaffold(
        appBar: barraSuperior(context),
        body: const EstadoVacio(titulo: 'Cita no encontrada', mensaje: ''),
      );
    }
    final titular = ref.watch(sesionProvider)!;
    final paciente =
        [
          titular,
          ...ref.watch(familiaProvider),
        ].where((p) => p.id == cita.pacienteId).firstOrNull ??
        titular;
    final esImagen = cita.prestacion.area == Area.ecografia;

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          EtiquetaEstado(cita.estado),
          const SizedBox(height: 12),
          Text(
            cita.prestacion.nombre,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            cita.prestacion.area.nombre,
            style: const TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 20),
          _Dato(Icons.person_outline, 'Paciente', paciente.nombre),
          _Dato(
            Icons.medical_information_outlined,
            'Profesional',
            '${cita.profesional.nombre}\n${cita.profesional.especialidad}',
          ),
          _Dato(
            Icons.calendar_today_outlined,
            'Fecha y hora',
            '${fechaLarga(cita.fecha)} · ${hora(cita.fecha)}',
          ),
          _Dato(
            cita.modalidad == Modalidad.presencial
                ? Icons.place_outlined
                : Icons.videocam_outlined,
            'Lugar',
            cita.modalidad == Modalidad.presencial
                ? '$nombreCentro · $direccionCentro${cita.sala != null ? '\n${cita.sala}' : ''}'
                : 'Videollamada desde la app',
          ),
          if (cita.prestacion.requiereOrden)
            _Dato(
              Icons.description_outlined,
              'Orden médica',
              cita.ordenAdjunta
                  ? 'Adjuntada'
                  : 'Pendiente: preséntela el día de la atención',
            ),
          if (cita.estado == EstadoCita.programada &&
              cita.prestacion.preparacion != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.alerta.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Preparación: ${cita.prestacion.preparacion!}'),
            ),
          ],
          const SizedBox(height: 24),
          if (cita.estado == EstadoCita.programada) ...[
            if (cita.modalidad == Modalidad.videollamada)
              FilledButton.icon(
                onPressed: () => mostrarAviso(
                  context,
                  'Prototipo: la videollamada se habilita 10 minutos antes de la hora.',
                ),
                icon: const Icon(Icons.videocam),
                label: const Text('Ingresar a la videollamada'),
              )
            else
              FilledButton.icon(
                onPressed: () => mostrarAviso(
                  context,
                  'Prototipo: se abriría el mapa con la dirección del centro.',
                ),
                icon: const Icon(Icons.directions_outlined),
                label: const Text('Cómo llegar'),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => mostrarAviso(
                context,
                'Prototipo: la cita se agregaría al calendario del teléfono.',
              ),
              icon: const Icon(Icons.event_outlined),
              label: const Text('Agregar a mi calendario'),
            ),
            const SizedBox(height: 12),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => _anular(context, ref, cita),
              child: const Text('Anular cita'),
            ),
          ],
          if (cita.estado == EstadoCita.atendida && esImagen)
            FilledButton.icon(
              onPressed: () => context.go('/inicio/examenes'),
              icon: const Icon(Icons.description_outlined),
              label: const Text('Ver informe del examen'),
            ),
          if (cita.estado != EstadoCita.programada) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push('/reservar'),
              child: const Text('Agendar nuevamente'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _anular(BuildContext context, WidgetRef ref, Cita cita) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Anular esta cita?'),
        content: Text(
          '${cita.prestacion.nombre}\n${fechaLarga(cita.fecha)} · ${hora(cita.fecha)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text(
              'Anular',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await ejecutar(
        context,
        () => ref.read(citasProvider.notifier).anular(cita.id),
        exito: 'La cita fue anulada.',
      );
    }
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.etiqueta, this.valor);
  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: AppColors.primario),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  etiqueta,
                  style: const TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valor,
                  style: const TextStyle(fontSize: 15.5, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
