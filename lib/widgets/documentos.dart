import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import 'comunes.dart';

/// Abre un PDF privado mediante un enlace temporal (válido 5 minutos).
Future<void> abrirDocumento(
  BuildContext context,
  WidgetRef ref, {
  required String? path,
  required String tabla,
  required String id,
}) async {
  if (path == null) {
    mostrarAviso(context, 'El documento aún no tiene un archivo adjunto.');
    return;
  }
  await ejecutar(context, () async {
    final url = await ref
        .read(backendProvider)
        .enlaceDocumento(path, tabla: tabla, id: id);
    if (url != null) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  });
}

/// Nombre del titular o del familiar al que pertenece un documento.
Persona? personaDe(WidgetRef ref, String pacienteId) {
  final titular = ref.watch(sesionProvider);
  for (final p in [?titular, ...ref.watch(familiaProvider)]) {
    if (p.id == pacienteId) return p;
  }
  return titular;
}
