import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/backend_supabase.dart';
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
    if (!ref.watch(backendProvider).esDemo) return const _IngresoSms();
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

// ---------------------------------------------------------------------------
// Ingreso real: teléfono -> código SMS -> (primera vez) RUT y consentimiento.

enum _Paso { telefono, codigo, registro }

class _IngresoSms extends ConsumerStatefulWidget {
  const _IngresoSms();

  @override
  ConsumerState<_IngresoSms> createState() => _IngresoSmsState();
}

class _IngresoSmsState extends ConsumerState<_IngresoSms> {
  final _telefono = TextEditingController();
  final _codigo = TextEditingController();
  final _rut = TextEditingController();
  final _nombre = TextEditingController();
  var _paso = _Paso.telefono;
  var _consiento = false;
  var _ocupado = false;

  @override
  void dispose() {
    for (final c in [_telefono, _codigo, _rut, _nombre]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _accion(Future<void> Function() f) async {
    setState(() => _ocupado = true);
    await ejecutar(context, f);
    if (mounted) setState(() => _ocupado = false);
  }

  void _enviarCodigo() {
    final digitos = _telefono.text.replaceAll(RegExp(r'\D'), '');
    if (digitos.length < 9) {
      mostrarAviso(context, 'Ingrese su celular de 9 dígitos.');
      return;
    }
    _accion(() async {
      await ref.read(backendProvider).enviarCodigo(_telefono.text);
      setState(() => _paso = _Paso.codigo);
    });
  }

  void _verificar() => _accion(() async {
    final ficha = await ref
        .read(backendProvider)
        .verificarCodigo(_telefono.text, _codigo.text);
    if (ficha == null) {
      setState(() => _paso = _Paso.registro);
    } else {
      await ref.read(sesionProvider.notifier).abrir(ficha);
    }
  });

  void _registrar() {
    if (_rut.text.trim().isEmpty || _nombre.text.trim().isEmpty) {
      mostrarAviso(context, 'Complete su RUT y su nombre.');
      return;
    }
    if (!_consiento) {
      mostrarAviso(context, 'Debe aceptar el tratamiento de sus datos.');
      return;
    }
    _accion(() async {
      final ficha = await ref
          .read(backendProvider)
          .registrar(
            rut: _rut.text,
            nombre: _nombre.text,
            consiento: _consiento,
          );
      await ref.read(sesionProvider.notifier).abrir(ficha);
    });
  }

  @override
  Widget build(BuildContext context) {
    final contenido = switch (_paso) {
      _Paso.telefono => [
        const _Titulo(
          'Bienvenido(a)',
          'Ingrese su celular. Le enviaremos un código por SMS para entrar, sin claves.',
        ),
        TextField(
          controller: _telefono,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Celular',
            prefixText: '+56 ',
            hintText: '9 1234 5678',
            prefixIcon: Icon(Icons.smartphone_outlined),
          ),
          onSubmitted: (_) => _enviarCodigo(),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _ocupado ? null : _enviarCodigo,
          child: const Text('Recibir código'),
        ),
      ],
      _Paso.codigo => [
        _Titulo(
          'Ingrese el código',
          'Lo enviamos al ${BackendSupabase.normalizarTelefono(_telefono.text)}.',
        ),
        TextField(
          controller: _codigo,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(
            labelText: 'Código de 6 dígitos',
            prefixIcon: Icon(Icons.sms_outlined),
          ),
          onSubmitted: (_) => _verificar(),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _ocupado ? null : _verificar,
          child: const Text('Ingresar'),
        ),
        TextButton(
          onPressed: _ocupado
              ? null
              : () => setState(() => _paso = _Paso.telefono),
          child: const Text('Cambiar número o reenviar'),
        ),
      ],
      _Paso.registro => [
        const _Titulo(
          'Complete su registro',
          'Es su primer ingreso. Con su RUT vinculamos su ficha del centro.',
        ),
        TextField(
          controller: _rut,
          decoration: const InputDecoration(
            labelText: 'RUT',
            hintText: '12.345.678-5',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nombre,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nombre completo',
            prefixIcon: Icon(Icons.person_outline),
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
      ],
    };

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
