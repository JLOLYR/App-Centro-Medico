import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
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
