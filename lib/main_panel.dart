import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'panel/datos_panel.dart';
import 'panel/panel.dart';

/// Panel web para secretaría, administración y profesionales.
/// Compilar: flutter build web -t lib/main_panel.dart --dart-define=...
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  await initializeDateFormatting('es_CL');
  if (modoDemo) {
    // Sin servidor: vista previa con datos de ejemplo para validar el panel.
    datos = PanelDemo();
  } else {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
    datos = PanelSupabase();
  }
  runApp(const PanelApp());
}
