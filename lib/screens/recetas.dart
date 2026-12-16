import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/demo_data.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/comunes.dart';
import '../widgets/documentos.dart';

class RecetasScreen extends ConsumerWidget {
  const RecetasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recetas = ref.watch(recetasProvider);
    final titular = ref.watch(sesionProvider);
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla(
            'Mis recetas',
            subtitulo: 'Recetas que le enviaron los profesionales del centro, a usted y a su familia.',
          ),
          if (recetas.isEmpty)
            const EstadoVacio(
              titulo: 'Sin recetas',
              mensaje:
                  'Cuando un profesional le envíe una receta, aparecerá aquí.',
              icono: Icons.medication_outlined,
            ),
          for (final r in recetas)
            OpcionTarjeta(
              titulo: r.profesional,
              subtitulo: [
                fechaLarga(r.fecha),
                if (r.pacienteId != titular?.id)
                  personaDe(ref, r.pacienteId)?.primerNombre ?? '',
              ].join(' · '),
              icono: Icons.medication_outlined,
              trailing: r.vigente
                  ? const Etiqueta('Vigente', color: AppColors.exito)
                  : const Etiqueta('Vencida', color: AppColors.textoSecundario),
              onTap: () => context.go('/inicio/recetas/${r.id}'),
            ),
        ],
      ),
    );
  }
}

class RecetaScreen extends ConsumerWidget {
  const RecetaScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(recetasProvider).firstWhere((e) => e.id == id);
    final paciente = personaDe(ref, r.pacienteId)!;
    final demo = ref.watch(backendProvider).esDemo;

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
                  demo ? 'Receta · Ejemplo de demostración' : 'Receta médica',
                  style: const TextStyle(color: AppColors.textoSecundario),
                ),
                const Divider(height: 28),
                _Linea('Paciente', paciente.nombre),
                _Linea('RUT', paciente.rut),
                _Linea('Fecha', fechaLarga(r.fecha)),
                _Linea('Profesional', r.profesional),
                if (r.vigenteHasta != null)
                  _Linea('Vigente hasta', fechaLarga(r.vigenteHasta!)),
                if (r.folioMinsal != null)
                  _Linea('Folio receta electrónica', r.folioMinsal!),
                const SizedBox(height: 16),
                const Text(
                  'Indicaciones',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(r.indicaciones, style: const TextStyle(height: 1.45)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              if (demo) {
                ref
                    .read(descargasProvider.notifier)
                    .agregar('Receta - ${fechaCorta(r.fecha)}.pdf');
                mostrarAviso(
                  context,
                  'Receta descargada. Puede verla en «Mis descargas».',
                );
                return;
              }
              abrirDocumento(
                context,
                ref,
                path: r.archivoPath,
                tabla: 'recetas',
                id: r.id,
              );
            },
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Ver receta firmada (PDF)'),
          ),
          const SizedBox(height: 16),
          Text(
            r.folioMinsal != null
                ? 'Presente el folio o el PDF en cualquier farmacia. Ante dudas, contáctenos al $telefonoCentro.'
                : 'Presente el PDF firmado en la farmacia. Ante dudas, contáctenos al $telefonoCentro.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea(this.etiqueta, this.valor);
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            etiqueta,
            style: const TextStyle(color: AppColors.textoSecundario),
          ),
        ),
        Expanded(
          child: Text(
            valor,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
