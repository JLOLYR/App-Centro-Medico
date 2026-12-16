import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../data/models.dart';
import '../theme.dart';

/// Logotipo del centro.
class LogoCentro extends StatelessWidget {
  const LogoCentro({super.key, this.tamano = 22});
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      height: tamano * 2.1,
      filterQuality: FilterQuality.medium,
      semanticLabel: nombreCentro,
      errorBuilder: (_, _, _) => Text(
        nombreCentro,
        style: TextStyle(
          fontSize: tamano * 0.9,
          fontWeight: FontWeight.w700,
          color: AppColors.primario,
        ),
      ),
    );
  }
}

/// Imagen de assets con un ícono de reemplazo si el archivo aún no existe.
class ImagenOIcono extends StatelessWidget {
  const ImagenOIcono({
    super.key,
    required this.ruta,
    required this.icono,
    this.ancho = 56,
    this.alto = 56,
    this.radio = 12,
  });
  final String? ruta;
  final IconData icono;
  final double ancho;
  final double alto;
  final double radio;

  @override
  Widget build(BuildContext context) {
    final reemplazo = Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(
        color: AppColors.primarioClaro,
        borderRadius: BorderRadius.circular(radio),
      ),
      child: Icon(icono, color: AppColors.primario, size: alto * 0.5),
    );
    if (ruta == null) return reemplazo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: Image.asset(
        ruta!,
        width: ancho,
        height: alto,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => reemplazo,
      ),
    );
  }
}

AppBar barraSuperior(
  BuildContext context, {
  List<Widget>? acciones,
  bool mostrarAtras = true,
}) {
  return AppBar(
    automaticallyImplyLeading: mostrarAtras,
    title: const LogoCentro(),
    actions: acciones,
  );
}

class TituloPantalla extends StatelessWidget {
  const TituloPantalla(this.texto, {super.key, this.subtitulo});
  final String texto;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          if (subtitulo != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitulo!,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textoSecundario,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Tarjeta seleccionable con ícono, texto y flecha.
class OpcionTarjeta extends StatelessWidget {
  const OpcionTarjeta({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.icono,
    this.leading,
    this.onTap,
    this.trailing,
    this.seleccionada = false,
  });

  final String titulo;
  final String? subtitulo;
  final IconData? icono;
  final Widget? leading;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool seleccionada;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: seleccionada ? AppColors.primarioClaro : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: seleccionada ? AppColors.primario : AppColors.borde,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 14),
                ] else if (icono != null) ...[
                  Icon(icono, color: AppColors.primario, size: 28),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitulo != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitulo!,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                trailing ??
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.textoSecundario,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.titulo,
    required this.mensaje,
    this.icono = Icons.inbox_outlined,
    this.accion,
  });
  final String titulo;
  final String mensaje;
  final IconData icono;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 56, color: AppColors.primario),
            const SizedBox(height: 16),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textoSecundario,
              ),
            ),
            if (accion != null) ...[const SizedBox(height: 20), accion!],
          ],
        ),
      ),
    );
  }
}

class Etiqueta extends StatelessWidget {
  const Etiqueta(
    this.texto, {
    super.key,
    this.color = AppColors.textoSecundario,
    this.icono,
  });
  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(
    this.texto, {
    super.key,
    this.radio = 22,
    this.color = AppColors.acento,
  });
  final String texto;
  final double radio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radio,
      backgroundColor: color,
      child: Text(
        texto.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: radio * 0.8,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Botón inferior fijo para pantallas de flujo.
class BotonInferior extends StatelessWidget {
  const BotonInferior({
    super.key,
    required this.texto,
    this.onPressed,
    this.icono,
  });
  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: FilledButton(
          onPressed: onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(texto),
              if (icono != null) ...[const SizedBox(width: 8), Icon(icono)],
            ],
          ),
        ),
      ),
    );
  }
}

void mostrarAviso(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating),
    );
}

/// Ejecuta una operación con el servidor y muestra el error, si lo hay.
/// Devuelve `true` si terminó bien.
Future<bool> ejecutar(
  BuildContext context,
  Future<void> Function() operacion, {
  String? exito,
}) async {
  try {
    await operacion();
    if (exito != null && context.mounted) mostrarAviso(context, exito);
    return true;
  } catch (e) {
    if (context.mounted) mostrarAviso(context, e.toString());
    return false;
  }
}

IconData iconoArea(Area area) => switch (area) {
  Area.ecografia => Icons.monitor_heart_outlined,
  Area.medicinaGeneral => Icons.medical_services_outlined,
  Area.matrona => Icons.pregnant_woman_rounded,
  Area.kinesiologia => Icons.accessibility_new_rounded,
  Area.fonoaudiologia => Icons.record_voice_over_outlined,
  Area.psicologia => Icons.psychology_outlined,
  Area.podologia => Icons.spa_outlined,
  Area.masoterapia => Icons.self_improvement_rounded,
};
