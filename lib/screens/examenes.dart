import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/demo_data.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/comunes.dart';
import '../widgets/documentos.dart';

class ExamenesScreen extends ConsumerWidget {
  const ExamenesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final informes = ref.watch(informesProvider);
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla(
            'Mis exámenes',
            subtitulo:
                'Informes e imágenes de sus exámenes realizados en el centro.',
          ),
          if (informes.isEmpty)
            const EstadoVacio(
              titulo: 'Sin exámenes',
              mensaje: 'Aquí aparecerán los informes de sus exámenes.',
              icono: Icons.description_outlined,
            ),
          for (final i in informes)
            OpcionTarjeta(
              titulo: i.examen,
              subtitulo: [
                fechaLarga(i.fecha),
                if (personaDe(ref, i.pacienteId)?.id !=
                    ref.watch(sesionProvider)?.id)
                  personaDe(ref, i.pacienteId)?.primerNombre ?? '',
              ].join(' · '),
              icono: Icons.description_outlined,
              trailing: i.disponible
                  ? const Etiqueta('Disponible', color: AppColors.exito)
                  : const Etiqueta('En proceso', color: AppColors.alerta),
              onTap: () => context.go('/inicio/examenes/${i.id}'),
            ),
        ],
      ),
    );
  }
}

class InformeScreen extends ConsumerWidget {
  const InformeScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(informesProvider).firstWhere((e) => e.id == id);
    final paciente = personaDe(ref, i.pacienteId)!;
    final demo = ref.watch(backendProvider).esDemo;

    if (!i.disponible) {
      return Scaffold(
        appBar: barraSuperior(context),
        body: EstadoVacio(
          titulo: 'Informe en proceso',
          mensaje:
              '${i.examen}\n\nSu examen está siendo informado por nuestro equipo médico. Le avisaremos cuando esté disponible.',
          icono: Icons.hourglass_top_rounded,
        ),
      );
    }

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borde),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LogoCentro(tamano: 18),
                const SizedBox(height: 4),
                Text(
                  demo
                      ? 'Informe ecográfico · Ejemplo de demostración'
                      : 'Informe de examen',
                  style: const TextStyle(color: AppColors.textoSecundario),
                ),
                const Divider(height: 28),
                _Linea('Paciente', paciente.nombre),
                _Linea('RUT', paciente.rut),
                _Linea('Examen', i.examen),
                _Linea('Fecha', fechaLarga(i.fecha)),
                const SizedBox(height: 16),
                const Text(
                  'Hallazgos',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(i.hallazgos, style: const TextStyle(height: 1.45)),
                const SizedBox(height: 16),
                const Text(
                  'Impresión diagnóstica',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(i.impresion, style: const TextStyle(height: 1.45)),
                const SizedBox(height: 20),
                Text(
                  i.medicoInformante,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Text(
                  'Médico radiólogo',
                  style: TextStyle(color: AppColors.textoSecundario),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              if (!demo) {
                abrirDocumento(
                  context,
                  ref,
                  path: i.archivoPath,
                  tabla: 'informes',
                  id: i.id,
                );
                return;
              }
              ref
                  .read(descargasProvider.notifier)
                  .agregar('Informe - ${i.examen}.pdf');
              mostrarAviso(
                context,
                'Informe descargado. Puede verlo en «Mis descargas».',
              );
            },
            icon: const Icon(Icons.download),
            label: const Text('Descargar informe PDF'),
          ),
          if (i.numeroImagenes > 0) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _visor(context, i.numeroImagenes),
              icon: const Icon(Icons.image_outlined),
              label: Text('Ver imágenes (${i.numeroImagenes})'),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => mostrarAviso(
              context,
              'Prototipo: se compartiría un enlace seguro y temporal con su médico tratante.',
            ),
            icon: const Icon(Icons.share_outlined),
            label: const Text('Compartir con mi médico'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Este informe debe ser interpretado por su médico tratante. Ante dudas, contáctenos al $telefonoCentro.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textoSecundario, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _visor(BuildContext context, int n) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Visor de imágenes'),
          ),
          body: PageView.builder(
            itemCount: n,
            itemBuilder: (_, k) => Center(
              child: InteractiveViewer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 300,
                      height: 380,
                      decoration: BoxDecoration(
                        gradient: const RadialGradient(
                          colors: [Color(0xFF9AA4B0), Color(0xFF1A1D22)],
                          radius: 0.8,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.image_search,
                        color: Colors.white38,
                        size: 80,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Imagen ${k + 1} de $n · Vista previa de demostración',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea(this.a, this.b);
  final String a;
  final String b;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            a,
            style: const TextStyle(color: AppColors.textoSecundario),
          ),
        ),
        Expanded(
          child: Text(b, style: const TextStyle(fontWeight: FontWeight.w500)),
        ),
      ],
    ),
  );
}
