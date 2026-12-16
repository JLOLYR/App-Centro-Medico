import 'package:app_centro_medico/data/backend.dart';
import 'package:app_centro_medico/data/backend_supabase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Normaliza y valida RUT', () {
    expect(normalizarRut('12.345.678-5'), '12345678-5');
    expect(normalizarRut('07654321-6'), '7654321-6');
    expect(normalizarRut('12.345.678-9'), isNull);
    expect(normalizarRut('abc'), isNull);
  });
  test('Correo interno coincide con la regla de la base', () {
    expect(
      BackendSupabase.correoInterno('6543210-K'),
      'p6543210k@pacientes.centromedicoekos.cl',
    );
  });
}
