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

class PrevisionNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? v) => state = v;
}

final previsionCotizarProvider = NotifierProvider<PrevisionNotifier, String?>(
  PrevisionNotifier.new,
);

class CotizarIntroScreen extends StatelessWidget {
  const CotizarIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barraSuperior(context, mostrarAtras: false),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.primarioClaro,
                child: Icon(
                  Icons.request_quote_outlined,
                  size: 48,
                  color: AppColors.primario,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Cotice su atención',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              const Text(
                'Conozca el valor estimado de ecografías, consultas y atenciones de nuestras especialidades según su previsión.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textoSecundario,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () => context.go('/cotizar/prevision'),
                child: const Text('Comenzar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CotizarPrevisionScreen extends ConsumerStatefulWidget {
  const CotizarPrevisionScreen({super.key});

  @override
  ConsumerState<CotizarPrevisionScreen> createState() =>
      _CotizarPrevisionScreenState();
}

class _CotizarPrevisionScreenState
    extends ConsumerState<CotizarPrevisionScreen> {
  String? _tipo;
  String? _isapre;

  @override
  void initState() {
    super.initState();
    final actual =
        ref.read(previsionCotizarProvider) ??
        ref.read(sesionProvider)?.prevision;
    if (actual == 'Fonasa' || actual == 'Particular') {
      _tipo = actual;
    } else if (actual != null && isapres.contains(actual)) {
      _tipo = 'Isapre';
      _isapre = actual;
    }
  }

  @override
  Widget build(BuildContext context) {
    final listo =
        _tipo == 'Fonasa' ||
        _tipo == 'Particular' ||
        (_tipo == 'Isapre' && _isapre != null);
    Widget opcion(String valor, IconData icono, String detalle) =>
        OpcionTarjeta(
          titulo: valor,
          subtitulo: detalle,
          icono: icono,
          seleccionada: _tipo == valor,
          trailing: Icon(
            _tipo == valor
                ? Icons.radio_button_checked
                : Icons.radio_button_off,
            color: AppColors.primario,
          ),
          onTap: () => setState(() => _tipo = valor),
        );

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        children: [
          const TituloPantalla(
            '¿Qué previsión de salud tiene?',
            subtitulo: 'Medicina general y fonoaudiología atienden con Fonasa e Isapre. Las demás especialidades atienden de forma particular a precios accesibles.',
          ),
          opcion('Fonasa', Icons.groups_outlined, 'Modalidad libre elección'),
          opcion('Isapre', Icons.apartment_outlined, 'Seleccione su isapre'),
          if (_tipo == 'Isapre')
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: DropdownButtonFormField<String>(
                initialValue: _isapre,
                hint: const Text('Seleccione su isapre'),
                items: [
                  for (final i in isapres)
                    DropdownMenuItem(value: i, child: Text(i)),
                ],
                onChanged: (v) => setState(() => _isapre = v),
              ),
            ),
          opcion(
            'Particular',
            Icons.payments_outlined,
            'Sin previsión o pago directo',
          ),
        ],
      ),
      bottomNavigationBar: BotonInferior(
        texto: 'Continuar',
        onPressed: listo
            ? () {
                ref
                    .read(previsionCotizarProvider.notifier)
                    .set(_tipo == 'Isapre' ? _isapre : _tipo);
                context.go('/cotizar/catalogo');
              }
            : null,
      ),
    );
  }
}

class CotizarCatalogoScreen extends ConsumerStatefulWidget {
  const CotizarCatalogoScreen({super.key});

  @override
  ConsumerState<CotizarCatalogoScreen> createState() =>
      _CotizarCatalogoScreenState();
}

class _CotizarCatalogoScreenState extends ConsumerState<CotizarCatalogoScreen> {
  String _filtro = '';
  Area? _area;

  @override
  Widget build(BuildContext context) {
    final prevision = ref.watch(previsionCotizarProvider) ?? 'Fonasa';
    final seleccion = ref.watch(cotizacionProvider);
    final lista =
        prestaciones
            .where(
              (p) =>
                  (_area == null || p.area == _area) &&
                  p.nombre.toLowerCase().contains(_filtro.toLowerCase()),
            )
            .toList()
          ..sort((a, b) => a.nombre.compareTo(b.nombre));

    return Scaffold(
      appBar: barraSuperior(context),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 100),
            children: [
              const TituloPantalla('Cotizar atención'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Icon(Icons.place_outlined, color: AppColors.primario),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$nombreCentro · Padre Las Casas',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => context.go('/cotizar/prevision'),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.apartment_outlined,
                        color: AppColors.primario,
                      ),
                      const SizedBox(width: 8),
                      Text(prevision, style: const TextStyle(fontSize: 16)),
                      const Icon(Icons.expand_more),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar exámenes, consultas, etc.',
                  ),
                  onChanged: (v) => setState(() => _filtro = v),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Todas'),
                        selected: _area == null,
                        onSelected: (_) => setState(() => _area = null),
                      ),
                    ),
                    for (final a in Area.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(a.nombre),
                          selected: _area == a,
                          onSelected: (_) => setState(() => _area = a),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                child: Text(
                  '${lista.length} resultados',
                  style: const TextStyle(color: AppColors.textoSecundario),
                ),
              ),
              for (final p in lista)
                OpcionTarjeta(
                  titulo: p.nombre,
                  seleccionada: seleccion.contains(p.id),
                  onTap: () =>
                      ref.read(cotizacionProvider.notifier).alternar(p.id),
                  trailing: seleccion.contains(p.id)
                      ? const CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primario,
                          child: Icon(Icons.check, color: Colors.white),
                        )
                      : Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primario,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.add,
                            color: AppColors.primario,
                          ),
                        ),
                ),
            ],
          ),
          if (seleccion.isNotEmpty)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(260, 52),
                  ),
                  onPressed: () => _resumen(context),
                  child: Text('Resumen cotización (${seleccion.length})'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _resumen(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Consumer(
        builder: (c, ref, _) {
          final seleccion = ref.watch(cotizacionProvider);
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(c).size.height * 0.8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: Text(
                      'Resumen de cotización',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final id in seleccion)
                          OpcionTarjeta(
                            titulo: prestacionPorId(id).nombre,
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.error,
                              ),
                              onPressed: () {
                                ref
                                    .read(cotizacionProvider.notifier)
                                    .quitar(id);
                                if (ref.read(cotizacionProvider).isEmpty) {
                                  Navigator.pop(c);
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  BotonInferior(
                    texto: 'Cotizar',
                    icono: Icons.arrow_forward,
                    onPressed: seleccion.isEmpty
                        ? null
                        : () {
                            Navigator.pop(c);
                            context.go('/cotizar/resultado');
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class CotizarResultadoScreen extends ConsumerWidget {
  const CotizarResultadoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prevision = ref.watch(previsionCotizarProvider) ?? 'Fonasa';
    final items = ref.watch(cotizacionProvider).map(prestacionPorId).toList();
    final conPrecio = items.where((p) => p.precioParticular != null).toList();
    final sinPrecio = items.where((p) => p.precioParticular == null).toList();
    double minDe(Prestacion p) =>
        p.precioParticular! * factorCopago(prevision, p.area).min;
    double maxDe(Prestacion p) =>
        p.precioParticular! * factorCopago(prevision, p.area).max;
    final totalMin = conPrecio.fold<double>(0, (s, p) => s + minDe(p));
    final totalMax = conPrecio.fold<double>(0, (s, p) => s + maxDe(p));
    final soloParticular =
        prevision != 'Particular' && items.any((p) => !p.area.aceptaPrevision);
    String rango(double a, double b) =>
        a == b ? formatoPesos(a) : '${formatoPesos(a)} - ${formatoPesos(b)}';

    return Scaffold(
      appBar: barraSuperior(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TituloPantalla('Su cotización está lista'),
          _Caja(
            child: Column(
              children: [
                _Par('Centro médico', nombreCentro),
                const SizedBox(height: 8),
                _Par('Previsión', prevision),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Caja(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prevision == 'Particular'
                      ? 'Valor total:'
                      : 'Copago total estimado:',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  conPrecio.isEmpty
                      ? 'No disponible'
                      : rango(totalMin, totalMax),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: AppColors.textoSecundario,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Este monto es solo referencial y puede variar según su cobertura y el bono que corresponda.',
                        style: TextStyle(color: AppColors.textoSecundario),
                      ),
                    ),
                  ],
                ),
                if (soloParticular) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Solo medicina general y fonoaudiología atienden con Fonasa o Isapre. El resto se cobra a valor particular.',
                    style: TextStyle(color: AppColors.textoSecundario),
                  ),
                ],
              ],
            ),
          ),
          if (conPrecio.isNotEmpty) ...[
            const _Subtitulo(
              Icons.check_circle_outline,
              'Con precio disponible',
              AppColors.exito,
            ),
            for (final p in conPrecio)
              _ItemPrecio(
                p.nombre,
                iconoArea(p.area),
                rango(minDe(p), maxDe(p)),
                nota: prevision != 'Particular' && !p.area.aceptaPrevision
                    ? 'Solo atención particular'
                    : null,
              ),
          ],
          if (sinPrecio.isNotEmpty) ...[
            const _Subtitulo(
              Icons.info_outline,
              'Sin precio disponible',
              AppColors.alerta,
            ),
            for (final p in sinPrecio)
              _ItemPrecio(p.nombre, iconoArea(p.area), 'Consultar'),
          ],
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '¿No encontró el precio que buscaba? Escríbanos por WhatsApp o llámenos al $telefonoCentro.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textoSecundario),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FilledButton(
              onPressed: items.isEmpty
                  ? null
                  : () {
                      ref
                          .read(reservaProvider.notifier)
                          .iniciarConPrestacion(
                            items.first,
                            ref.read(sesionProvider)!.id,
                          );
                      context.push('/reservar/hora');
                    },
              child: Text(
                items.length > 1
                    ? 'Reservar ${items.first.nombre.toLowerCase()}'
                    : 'Ir a reservar',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton(
              onPressed: () {
                ref.read(cotizacionProvider.notifier).limpiar();
                context.go('/cotizar/catalogo');
              },
              child: const Text('Volver a cotizar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Caja extends StatelessWidget {
  const _Caja({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 20),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.fondoTarjeta,
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );
}

class _Par extends StatelessWidget {
  const _Par(this.a, this.b);
  final String a;
  final String b;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text('$a:', style: const TextStyle(fontSize: 15.5)),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          b,
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

class _Subtitulo extends StatelessWidget {
  const _Subtitulo(this.icono, this.texto, this.color);
  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
    child: Row(
      children: [
        Icon(icono, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _ItemPrecio extends StatelessWidget {
  const _ItemPrecio(this.nombre, this.icono, this.precio, {this.nota});
  final String nombre;
  final IconData icono;
  final String precio;
  final String? nota;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    child: Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.fondoTarjeta,
          child: Icon(icono, color: AppColors.texto),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nombre, style: const TextStyle(fontSize: 15.5)),
              if (nota != null)
                Text(
                  nota!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textoSecundario,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: Text(
            precio,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
