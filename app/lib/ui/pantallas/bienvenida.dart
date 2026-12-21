import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../../config.dart';
import '../../estado/alcance.dart';
import '../componentes/comunes.dart';
import '../tema.dart';

/// Pantalla 1: registro del cliente con nombre y teléfono, o acceso del personal con PIN.
class PantallaBienvenida extends StatefulWidget {
  const PantallaBienvenida({super.key});
  @override
  State<PantallaBienvenida> createState() => _PantallaBienvenidaState();
}

class _PantallaBienvenidaState extends State<PantallaBienvenida> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    final vm = Alcance.de(context).sesion;
    final ok = await vm.registrar(_nombre.text, _telefono.text);
    if (!ok && mounted) avisar(context, vm.error!, error: true);
  }

  Future<void> _accesoPersonal() async {
    final pin = TextEditingController();
    final valor = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Acceso del personal'),
        content: TextField(
          key: const Key('campoPin'),
          controller: pin,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 8,
          decoration: InputDecoration(
            labelText: 'PIN del mostrador',
            helperText: Config.modoDemo ? 'Modo demostración: ${Config.pinDemo}' : null,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            onPressed: () => Navigator.pop(ctx, pin.text),
            child: const Text('Entrar'),
          ),
        ],
      ),
    );
    if (valor == null || !mounted) return;
    final vm = Alcance.de(context).sesion;
    if (!await vm.entrarPersonal(valor) && mounted) avisar(context, vm.error!, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final vm = Alcance.de(context).sesion;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const _Logo(),
                  const SizedBox(height: 8),
                  Text('Aparta tu lista escolar y recógela sin hacer fila.',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 28),
                  TextFormField(
                    key: const Key('campoNombre'),
                    controller: _nombre,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nombre completo', prefixIcon: Icon(Icons.person_outline)),
                    validator: validarNombre,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('campoTelefono'),
                    controller: _telefono,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'Teléfono (10 dígitos)', prefixIcon: Icon(Icons.phone_outlined)),
                    validator: validarTelefono,
                  ),
                  const SizedBox(height: 24),
                  ListenableBuilder(
                    listenable: vm,
                    builder: (_, _) => FilledButton(
                      key: const Key('botonEntrar'),
                      onPressed: vm.cargando ? null : _entrar,
                      child: vm.cargando
                          ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : const Text('Entrar'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _accesoPersonal,
                    icon: const Icon(Icons.badge_outlined),
                    label: const Text('Soy personal de la papelería'),
                  ),
                  if (Config.modoDemo) ...[
                    const SizedBox(height: 16),
                    Text('Modo demostración: los datos viven solo en este dispositivo.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall!.copyWith(color: Colors.black54)),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          width: 88,
          height: 88,
          decoration: const BoxDecoration(color: azulPE, shape: BoxShape.circle),
          child: const Icon(Icons.edit_note, size: 54, color: amarilloPE),
        ),
        const SizedBox(height: 12),
        Text('Punto Escolar',
            style: Theme.of(context).textTheme.headlineMedium!.copyWith(color: azulPE, fontWeight: FontWeight.bold)),
      ]);
}
