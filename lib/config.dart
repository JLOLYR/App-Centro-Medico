/// Configuración de conexión. Se entrega al compilar, por ejemplo:
///
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_KEY=sb_publishable_...
///
/// Sin estas variables la app funciona en modo demostración (datos locales).
/// La clave «publishable» (o la antigua «anon») es pública por diseño: la
/// seguridad la dan las políticas por fila de la base. Nunca incluya aquí la
/// clave «secret» ni la «service_role».
library;

const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');

bool get modoDemo => supabaseUrl.isEmpty || supabaseKey.isEmpty;
