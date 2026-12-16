import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/app_state.dart';
import 'data/demo_data.dart';
import 'router.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await initializeDateFormatting('es_CL');
  final contenedor = ProviderContainer();
  if (!modoDemo) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    // Si ya había una sesión abierta en este dispositivo, se recupera.
    try {
      final ficha = await contenedor.read(backendProvider).sesionActual();
      if (ficha != null) {
        await contenedor.read(sesionProvider.notifier).abrir(ficha);
      }
    } catch (_) {
      // Sin conexión: se pedirá ingresar nuevamente.
    }
  }
  runApp(
    UncontrolledProviderScope(
      container: contenedor,
      child: const AppCentroMedico(),
    ),
  );
}

class AppCentroMedico extends ConsumerWidget {
  const AppCentroMedico({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: nombreCentro,
      // Permite desplazar listas y carruseles arrastrando con el mouse (web y escritorio).
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      debugShowCheckedModeBanner: false,
      theme: construirTema(),
      routerConfig: ref.watch(routerProvider),
      // En pantallas anchas (navegador de escritorio) se muestra con ancho de teléfono.
      builder: (context, child) => ColoredBox(
        color: const Color(0xFFE8F1FB),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
      locale: const Locale('es', 'CL'),
      supportedLocales: const [Locale('es', 'CL'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
