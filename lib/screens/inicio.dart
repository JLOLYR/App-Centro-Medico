import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/demo_data.dart';
import '../data/models.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/comunes.dart';
import 'reservar.dart';

class InicioScreen extends ConsumerWidget {
  const InicioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(sesionProvider);
    final noLeidas = ref.watch(noLeidasProvider);
    final ahora = DateTime.now();
    final proximas =
        ref
            .watch(citasProvider)
            .where(
              (c) =>
                  c.estado == EstadoCita.programada && c.fecha.isAfter(ahora),
            )
            .toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));

    return Scaffold(
      appBar: barraSuperior(
        context,
        mostrarAtras: false,
        acciones: [
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () => context.push('/notificaciones'),
            icon: Badge(
              isLabelVisible: noLeidas > 0,
              label: Text('$noLeidas'),
              child: const Icon(Icons.notifications_none, size: 28),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text(
              '¡Hola, ${usuario?.primerNombre ?? ''}!',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
          ),
          if (proximas.isEmpty)
            const _TarjetaSinCitas()
          else
            _TarjetaProximaCita(cita: proximas.first, total: proximas.length),
          const SizedBox(height: 12),
          _TarjetaPreventiva(onTap: () => context.go('/inicio/preventiva')),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Text(
              'Mis accesos',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          FilaDesplazable(
            alto: 112,
            children: [
              _Acceso(
                icono: Icons.description_outlined,
                texto: 'Mis exámenes',
                onTap: () => context.go('/inicio/examenes'),
              ),
              _Acceso(
                icono: Icons.medication_outlined,
                texto: 'Mis recetas',
                onTap: () => context.go('/inicio/recetas'),
              ),
              _Acceso(
                icono: Icons.family_restroom_outlined,
                texto: 'Mi familia',
                onTap: () => context.go('/menu/familia'),
              ),
              _Acceso(
                icono: Icons.favorite_border,
                texto: 'Mis médicos',
                onTap: () => context.go('/menu/medicos'),
              ),
              _Acceso(
                icono: Icons.request_quote_outlined,
                texto: 'Cotizar',
                onTap: () => context.go('/cotizar'),
              ),
              _Acceso(
                icono: Icons.download_outlined,
                texto: 'Descargas',
                onTap: () => context.go('/menu/descargas'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _Carrusel(),
        ],
      ),
    );
  }
}

class _TarjetaSinCitas extends StatelessWidget {
  const _TarjetaSinCitas();

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      child: Column(
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.primarioClaro,
            child: Icon(Icons.event, color: AppColors.primario, size: 30),
          ),
          const SizedBox(height: 14),
          const Text(
            'Sin citas programadas',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Por ahora no tiene citas agendadas.',
            style: TextStyle(color: AppColors.textoSecundario, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.push('/reservar'),
            child: const Text('Agendar una cita'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaProximaCita extends StatelessWidget {
  const _TarjetaProximaCita({required this.cita, required this.total});
  final Cita cita;
  final int total;

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Su próxima cita',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textoSecundario,
                ),
              ),
              const Spacer(),
              if (total > 1)
                Etiqueta('$total programadas', color: AppColors.primario),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            cita.prestacion.nombre,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            cita.profesional.nombre,
            style: const TextStyle(color: AppColors.textoSecundario),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.primario,
              ),
              const SizedBox(width: 6),
              Text(fechaLarga(cita.fecha)),
              const SizedBox(width: 16),
              const Icon(Icons.schedule, size: 18, color: AppColors.primario),
              const SizedBox(width: 6),
              Text(hora(cita.fecha)),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () => context.go('/citas/${cita.id}'),
            child: const Text('Ver detalle'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaPreventiva extends StatelessWidget {
  const _TarjetaPreventiva({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: AppColors.primarioClaro,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Etiqueta(
                        '${preventivosDemo.length} preventivos recomendados',
                        color: AppColors.primario,
                        icono: Icons.auto_awesome,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Mi salud preventiva',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Le mostramos los controles preventivos recomendados para usted.',
                        style: TextStyle(color: AppColors.textoSecundario),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.health_and_safety_outlined,
                  size: 54,
                  color: AppColors.primario,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso({
    required this.icono,
    required this.texto,
    required this.onTap,
  });
  final IconData icono;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 104,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icono, size: 32, color: AppColors.primario),
                const SizedBox(height: 8),
                Text(
                  texto,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Carrusel extends StatefulWidget {
  const _Carrusel();

  @override
  State<_Carrusel> createState() => _CarruselState();
}

class _CarruselState extends State<_Carrusel> {
  int _pagina = 0;
  final _controlador = PageController(viewportFraction: 0.9);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Avance automático cada 5 segundos.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_controlador.hasClients) return;
      final siguiente = (_pagina + 1) % _banners.length;
      _controlador.animateToPage(
        siguiente,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
      );
    });
  }

  void _ir(int i) {
    final destino = (i + _banners.length) % _banners.length;
    _controlador.animateToPage(
      destino,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controlador.dispose();
    super.dispose();
  }

  static const _banners = [
    (
      titulo: 'Ecografías con médico radiólogo',
      texto:
          'Mamaria, abdominal, tiroidea, doppler y más, sin viajar a Temuco.',
      icono: Icons.monitor_heart_outlined,
      color: AppColors.primario,
    ),
    (
      titulo: 'Primer centro médico privado de Padre Las Casas',
      texto: 'Atención cercana, precios accesibles y estacionamiento gratuito.',
      icono: Icons.local_hospital_outlined,
      color: Color(0xFF0296B2),
    ),
    (
      titulo: '8 especialidades',
      texto: 'Medicina general, matrona, kinesiología, fonoaudiología, psicología, podología y masoterapia.',
      icono: Icons.groups_2_outlined,
      color: Color(0xFF014A96),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 170,
          child: Stack(
            children: [
              PageView.builder(
                controller: _controlador,
                itemCount: _banners.length,
                onPageChanged: (p) => setState(() => _pagina = p),
                itemBuilder: (_, i) {
                  final b = _banners[i];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: b.color,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                b.titulo,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                b.texto,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(b.icono, color: Colors.white70, size: 60),
                      ],
                    ),
                  );
                },
              ),
              BotonFlecha(izquierda: true, onPressed: () => _ir(_pagina - 1)),
              BotonFlecha(izquierda: false, onPressed: () => _ir(_pagina + 1)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _banners.length; i++)
              GestureDetector(
                onTap: () => _controlador.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                ),
                child: Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _pagina ? AppColors.primario : AppColors.borde,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class SaludPreventivaScreen extends ConsumerWidget {
  const SaludPreventivaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const TituloPantalla(
            'Mi salud preventiva',
            subtitulo: 'Controles recomendados según su edad y sexo.',
          ),
          for (final p in preventivosDemo)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.borde),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.titulo,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.detalle,
                      style: const TextStyle(color: AppColors.textoSecundario),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () {
                        final prest = prestacionPorId(p.prestacionId);
                        ref
                            .read(reservaProvider.notifier)
                            .iniciarConPrestacion(
                              prest,
                              ref.read(sesionProvider)!.id,
                            );
                        context.push('/reservar/hora');
                      },
                      child: const Text('Agendar'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Fila horizontal que se puede deslizar con el dedo, arrastrar con el mouse
/// o mover con las flechas laterales.
class FilaDesplazable extends StatefulWidget {
  const FilaDesplazable({
    super.key,
    required this.alto,
    required this.children,
  });
  final double alto;
  final List<Widget> children;

  @override
  State<FilaDesplazable> createState() => _FilaDesplazableState();
}

class _FilaDesplazableState extends State<FilaDesplazable> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _mover(double delta) {
    if (!_scroll.hasClients) return;
    final destino = (_scroll.offset + delta).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      destino,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.alto,
      child: Stack(
        children: [
          ListView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: widget.children,
          ),
          BotonFlecha(izquierda: true, onPressed: () => _mover(-220)),
          BotonFlecha(izquierda: false, onPressed: () => _mover(220)),
        ],
      ),
    );
  }
}

class BotonFlecha extends StatelessWidget {
  const BotonFlecha({
    super.key,
    required this.izquierda,
    required this.onPressed,
  });
  final bool izquierda;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: izquierda ? 2 : null,
      right: izquierda ? null : 2,
      top: 0,
      bottom: 0,
      child: Center(
        child: Material(
          color: Colors.white.withValues(alpha: 0.92),
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                izquierda ? Icons.chevron_left : Icons.chevron_right,
                color: AppColors.primario,
                size: 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
