import 'package:app_centro_medico/panel/datos_panel.dart';
import 'package:app_centro_medico/panel/panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1400, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await initializeDateFormatting('es');
  await initializeDateFormatting('es_CL');
  datos = PanelDemo();
  await t.pumpWidget(const PanelApp());
  await t.pumpAndSettle();
  await t.tap(find.text('Ingresar'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Secretaría ve la agenda y marca una cita como atendida', (t) async {
    await _pump(t);
    expect(find.text('Nueva cita'), findsOneWidget);
    final antes = find.text('atendida').evaluate().length;
    await t.tap(find.byIcon(Icons.more_vert).at(1));
    await t.pumpAndSettle();
    await t.tap(find.text('Marcar atendida'));
    await t.pumpAndSettle();
    expect(find.text('atendida').evaluate().length, antes + 1);
  });

  testWidgets('Publicar un informe lo quita de pendientes', (t) async {
    await _pump(t);
    await t.tap(find.text('Por publicar'));
    await t.pumpAndSettle();
    expect(find.text('Ecografía músculo esquelética de rodilla'), findsOneWidget);
    await t.tap(find.text('Publicar'));
    await t.pumpAndSettle();
    expect(find.text('Ecografía músculo esquelética de rodilla'), findsNothing);
  });

  testWidgets('Ficha de paciente muestra informes y recetas', (t) async {
    await _pump(t);
    await t.tap(find.text('Pacientes'));
    await t.pumpAndSettle();
    await t.tap(find.text('Camila Fuentes Araya'));
    await t.pumpAndSettle();
    expect(find.text('Subir receta'), findsOneWidget);
    expect(find.text('Ecografía músculo esquelética de hombro derecho'), findsOneWidget);
    expect(find.textContaining('Paracetamol'), findsOneWidget);
  });
}
