import 'package:app_centro_medico/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await initializeDateFormatting('es');
  await initializeDateFormatting('es_CL');
  await t.pumpWidget(const ProviderScope(child: AppCentroMedico()));
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Inicio de sesión lleva a la pantalla de inicio', (t) async {
    await _pump(t);
    expect(find.text('Bienvenido(a)'), findsOneWidget);
    await _tap(t, find.text('Ingresar'));
    expect(find.text('¡Hola, Camila!'), findsOneWidget);
    expect(find.text('Sin citas programadas'), findsOneWidget);
  });

  testWidgets('Flujo completo de agendamiento de una ecografía', (t) async {
    await _pump(t);
    await _tap(t, find.text('Ingresar'));
    await _tap(t, find.text('Agendar una cita'));
    await _tap(t, find.text('Por área o especialidad'));
    await _tap(t, find.text('Ecografías'));
    await _tap(t, find.text('Ecografía abdominal'));
    // Elige la primera hora disponible del primer día con horas.
    final hora = find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d\d:\d\d$').hasMatch(w.data ?? ''));
    if (hora.evaluate().isEmpty) {
      // Día sin horas: avanzar al siguiente.
      await _tap(t, find.text('${DateTime.now().add(const Duration(days: 2)).day}').first);
    }
    await _tap(t, find.byWidgetPredicate((w) => w is Text && RegExp(r'^\d\d:\d\d$').hasMatch(w.data ?? '')).first);
    await _tap(t, find.text('Continuar'));
    expect(find.text('Confirme su cita'), findsOneWidget);
    await _tap(t, find.text('Fotografiar o adjuntar orden'));
    await _tap(t, find.text('Tomar foto'));
    await _tap(t, find.text('He leído las indicaciones de preparación'));
    await _tap(t, find.text('Confirmar cita'));
    expect(find.text('¡Su cita quedó agendada!'), findsOneWidget);
    await _tap(t, find.text('Ver mis citas'));
    expect(find.text('Ecografía abdominal'), findsOneWidget);
  });

  testWidgets('Cotizador calcula copago con Fonasa', (t) async {
    await _pump(t);
    await _tap(t, find.text('Ingresar'));
    await _tap(t, find.text('Cotizar').last);
    await _tap(t, find.text('Comenzar'));
    await _tap(t, find.text('Continuar'));
    await t.enterText(find.byType(TextField), 'consulta de med');
    await t.pumpAndSettle();
    await _tap(t, find.text('Consulta de medicina general'));
    await _tap(t, find.text('Resumen cotización (1)'));
    await _tap(t, find.descendant(of: find.byType(BottomSheet), matching: find.text('Cotizar')));
    expect(find.text('Su cotización está lista'), findsOneWidget);
    expect(find.text('\$7.500 - \$12.500'), findsWidgets);
  });

  testWidgets('Informe radiológico se descarga', (t) async {
    await _pump(t);
    await _tap(t, find.text('Ingresar'));
    await _tap(t, find.text('Mis exámenes'));
    await _tap(t, find.text('Ecografía abdominal'));
    await _tap(t, find.text('Descargar informe PDF'));
    expect(find.textContaining('Informe descargado'), findsOneWidget);
  });

  testWidgets('Receta enviada por el médico se ve en «Mis recetas»', (t) async {
    await _pump(t);
    await _tap(t, find.text('Ingresar'));
    await _tap(t, find.text('Mis recetas'));
    expect(find.text('Vigente'), findsOneWidget);
    expect(find.text('Vencida'), findsOneWidget);
    await _tap(t, find.text('Vigente'));
    expect(find.text('Folio receta electrónica'), findsOneWidget);
    expect(find.textContaining('Paracetamol 500 mg'), findsOneWidget);
    await _tap(t, find.text('Ver receta firmada (PDF)'));
    expect(find.textContaining('Receta descargada'), findsOneWidget);
  });
}
