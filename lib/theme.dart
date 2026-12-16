import 'package:material_ui/material_ui.dart';

/// Colores de Centro Médico Ekos; tipografía (Nunito) y estilo de las capturas de referencia.
class AppColors {
  static const primario = Color(0xFF0264C9); // azul del logo y sitio de Ekos
  static const primarioClaro = Color(0xFFE8F1FB);
  static const banner = Color(0xFFD5E6F8);
  static const acento = Color(0xFF0296B2); // celeste del sitio
  static const fondoTarjeta = Color(0xFFF5F5F5);
  static const borde = Color(0xFFDADADA);
  static const texto = Color(0xFF1F1F1F);
  static const textoSecundario = Color(0xFF5F6368);
  static const exito = Color(0xFF198754);
  static const alerta = Color(0xFF9E8A1E);
  static const error = Color(0xFFB02A2A);
}

ThemeData construirTema() {
  final esquema = ColorScheme.fromSeed(
    seedColor: AppColors.primario,
    primary: AppColors.primario,
    secondary: AppColors.acento,
    surface: Colors.white,
  );
  final base = ThemeData(
    colorScheme: esquema,
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Nunito',
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.texto,
      displayColor: AppColors.texto,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.primario),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.fondoTarjeta,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: const Color(0xFFF0F0F0),
      selectedColor: AppColors.primario,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: 'Nunito',
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      checkmarkColor: Colors.white,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.borde, space: 1),
  );
}
