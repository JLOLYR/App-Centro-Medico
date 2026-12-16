import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/demo_data.dart';
import '../theme.dart';
import '../widgets/comunes.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _rut = TextEditingController(text: '12.345.678-5');
  final _clave = TextEditingController(text: 'demo1234');
  bool _ocultar = true;

  @override
  void dispose() {
    _rut.dispose();
    _clave.dispose();
    super.dispose();
  }

  void _ingresar() {
    if (_rut.text.trim().isEmpty || _clave.text.isEmpty) {
      mostrarAviso(context, 'Ingrese su RUT y su clave.');
      return;
    }
    ref.read(sesionProvider.notifier).iniciar();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(backendProvider).esDemo) return const _IngresoClave();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: LogoCentro(tamano: 30)),
                  const SizedBox(height: 40),
                  const Text(
                    'Bienvenido(a)',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ingrese con su RUT para agendar, revisar sus citas y descargar sus informes.',
                    style: TextStyle(
                      color: AppColors.textoSecundario,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _rut,
                    decoration: const InputDecoration(
                      labelText: 'RUT',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _clave,
                    obscureText: _ocultar,
                    decoration: InputDecoration(
                      labelText: 'Clave',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _ocultar
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(() => _ocultar = !_ocultar),
                      ),
                    ),
                    onSubmitted: (_) => _ingresar(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => mostrarAviso(
                        context,
                        'Prototipo: se enviaría un enlace de recuperación a su correo.',
                      ),
                      child: const Text('¿Olvidó su clave?'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _ingresar,
                    child: const Text('Ingresar'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => mostrarAviso(
                      context,
                      'Prototipo: aquí se abriría el formulario de registro.',
                    ),
                    child: const Text('Crear cuenta'),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Prototipo con datos de demostración.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textoSecundario,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------// ---------------------------------------------------------------------------
// Ingreso real: RUT y clave (gratuito, sin SMS ni correo).

class _IngresoClave extends ConsumerStatefulWidget {
  const _IngresoClave();

  @override
  ConsumerState<_IngresoClave> createState() => _IngresoClaveState();
}

class _IngresoClaveState extends ConsumerState<_IngresoClave> {
  final _rut = TextEditingController();
  final _clave = TextEditingController();
  final _clave2 = TextEditingController();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  var _crear = false;
  var _consiento = false;
  var _ocupado = false;
  var _ocultar = true;

  @override
  void dispose() {
    for (final c in [_rut, _clave, _clave2, _nombre, _telefono]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _accion(Future<void> Function() f) async {
    setState(() => _ocupado = true);
    await ejecutar(context, f);
    if (mounted) setState(() => _ocupado = false);
  }

  void _ingresar() {
    if (_rut.text.trim().isEmpty || _clave.text.isEmpty) {
      mostrarAviso(context, 'Ingrese su RUT y su clave.');
      return;
    }
    _accion(() async {
      final ficha = await ref
          .read(backendProvider)
          .ingresar(_rut.text, _clave.text);
      if (ficha == null) {
        setState(() => _crear = true);
        if (mounted) {
          mostrarAviso(context, 'Complete su registro para continuar.');
        }
      } else {
        await ref.read(sesionProvider.notifier).abrir(ficha);
      }
    });
  }

  void _registrar() {
    String? error;
    if (_rut.text.trim().isEmpty || _nombre.text.trim().isEmpty) {
      error = 'Complete su RUT y su nombre.';
    } else if (_telefono.text.replaceAll(RegExp(r'\D'), '').length < 9) {
      error = 'Ingrese su celular de 9 dígitos.';
    } else if (_clave.text.length < 6) {
      error = 'La clave debe tener al menos 6 caracteres.';
    } else if (_clave.text != _clave2.text) {
      error = 'Las claves no coinciden.';
    } else if (!_consiento) {
      error = 'Debe aceptar el tratamiento de sus datos.';
    }
    if (error != null) {
      mostrarAviso(context, error);
      return;
    }
    _accion(() async {
      final ficha = await ref
          .read(backendProvider)
          .crearCuenta(
            rut: _rut.text,
            nombre: _nombre.text,
            telefono: _telefono.text,
            clave: _clave.text,
            consiento: _consiento,
          );
      await ref.read(sesionProvider.notifier).abrir(ficha);
    });
  }

  @override
  Widget build(BuildContext context) {
    final campoClave = TextField(
      controller: _clave,
      obscureText: _ocultar,
      decoration: InputDecoration(
        labelText: _crear ? 'Cree una clave (mínimo 6 caracteres)' : 'Clave',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(
            _ocultar
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _ocultar = !_ocultar),
        ),
      ),
      onSubmitted: (_) => _crear ? null : _ingresar(),
    );
    final campoRut = TextField(
      controller: _rut,
      decoration: const InputDecoration(
        labelText: 'RUT',
        hintText: '12.345.678-5',
        prefixIcon: Icon(Icons.badge_outlined),
      ),
    );

    final contenido = _crear
        ? <Widget>[
            const _Titulo(
              'Crear cuenta',
              'Con su RUT vinculamos su ficha del centro. Si ya se atendió, use el celular que dejó registrado.',
            ),
            campoRut,
            const SizedBox(height: 14),
            TextField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _telefono,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Celular',
                prefixText: '+56 ',
                hintText: '9 1234 5678',
                prefixIcon: Icon(Icons.smartphone_outlined),
              ),
            ),
            const SizedBox(height: 14),
            campoClave,
            const SizedBox(height: 14),
            TextField(
              controller: _clave2,
              obscureText: _ocultar,
              decoration: const InputDecoration(
                labelText: 'Repita la clave',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              value: _consiento,
              onChanged: (v) => setState(() => _consiento = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Autorizo al centro a tratar mis datos de salud para agendar y '
                'entregarme resultados y recetas (Ley 21.719).',
                style: TextStyle(fontSize: 14),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _ocupado ? null : _registrar,
              child: const Text('Crear mi cuenta'),
            ),
            TextButton(
              onPressed: _ocupado ? null : () => setState(() => _crear = false),
              child: const Text('Ya tengo cuenta'),
            ),
          ]
        : <Widget>[
            const _Titulo(
              'Bienvenido(a)',
              'Ingrese con su RUT y su clave para agendar, revisar sus citas, exámenes y recetas.',
            ),
            campoRut,
            const SizedBox(height: 14),
            campoClave,
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => mostrarAviso(
                  context,
                  'Para recuperar su clave, comuníquese con el centro al $telefonoCentro.',
                ),
                child: const Text('¿Olvidó su clave?'),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _ocupado ? null : _ingresar,
              child: const Text('Ingresar'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _ocupado ? null : () => setState(() => _crear = true),
              child: const Text('Crear cuenta'),
            ),
          ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: LogoCentro(tamano: 30)),
                  const SizedBox(height: 40),
                  ...contenido,
                  if (_ocupado)
                    const Padding(
                      padding: EdgeInsets.only(top: 20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.titulo, this.texto);
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          texto,
          style: const TextStyle(
            color: AppColors.textoSecundario,
            fontSize: 15,
          ),
        ),
      ],
    ),
  );
}
