import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../../datos/repositorio.dart';
import '../../estado/alcance.dart';
import '../componentes/comunes.dart';
import '../tema.dart';
import 'catalogo.dart';

/// Pantalla 3: carrito con IVA desglosado y confirmación del apartado.
class PantallaCarrito extends StatelessWidget {
  final VoidCallback irACatalogo;
  final VoidCallback irAPedidos;
  const PantallaCarrito({super.key, required this.irACatalogo, required this.irAPedidos});

  @override
  Widget build(BuildContext context) {
    final carrito = Alcance.de(context).carrito;
    return ListenableBuilder(
      listenable: carrito,
      builder: (context, _) {
        if (carrito.vacio) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const MensajeCentral(icono: Icons.shopping_cart_outlined, texto: 'Tu carrito está vacío.'),
              OutlinedButton(onPressed: irACatalogo, child: const Text('Ver catálogo')),
            ]),
          );
        }
        return Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(12), children: [
              for (final (p, n) in carrito.renglones)
                Card(
                  child: ListTile(
                    title: Text(p.nombre),
                    subtitle: Text('${formatoPesos(p.precioCentavos)} c/u · ${formatoPesos(p.precioCentavos * n)}'),
                    trailing: Selector(
                      cantidad: n,
                      alCambiar: (v) {
                        final err = carrito.fijar(p, v);
                        if (err != null) avisar(context, err, error: true);
                      },
                    ),
                  ),
                ),
            ]),
          ),
          Material(
            elevation: 8,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TablaTotales(carrito.totales),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('botonApartar'),
                  onPressed: () async {
                    final pedido = await Navigator.of(context).push<Pedido>(
                      MaterialPageRoute(builder: (_) => const PantallaConfirmar()),
                    );
                    if (pedido != null && context.mounted) {
                      await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => PantallaPedidoConfirmado(pedido: pedido)));
                      irAPedidos();
                    }
                  },
                  icon: const Icon(Icons.event_available),
                  label: Text('Apartar ${carrito.piezas} piezas'),
                ),
              ]),
            ),
          ),
        ]);
      },
    );
  }
}

/// Elegir fecha de recogida y notas antes de enviar el pedido.
class PantallaConfirmar extends StatefulWidget {
  const PantallaConfirmar({super.key});
  @override
  State<PantallaConfirmar> createState() => _PantallaConfirmarState();
}

class _PantallaConfirmarState extends State<PantallaConfirmar> {
  late DateTime _fecha;
  final _notas = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fecha = DateTime.now().add(const Duration(days: 1));
    if (_fecha.weekday == DateTime.sunday) _fecha = _fecha.add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: maxDiasRecogida)),
      selectableDayPredicate: (d) => d.weekday != DateTime.sunday,
      helpText: 'Día para recoger',
    );
    if (f != null) setState(() => _fecha = f);
  }

  Future<void> _confirmar() async {
    final a = Alcance.de(context);
    final err = validarFechaRecogida(_fecha, DateTime.now());
    if (err != null) return avisar(context, err, error: true);
    try {
      final pedido = await a.carrito.confirmar(a.sesion.sesion!, _fecha, _notas.text);
      if (mounted) Navigator.of(context).pop(pedido);
    } on ErrorPE catch (e) {
      if (mounted) avisar(context, e.mensaje, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final carrito = Alcance.de(context).carrito;
    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar apartado')),
      body: ListenableBuilder(
        listenable: carrito,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
          Text('¿Cuándo pasas por tu pedido?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('botonFecha'),
            onPressed: _elegirFecha,
            icon: const Icon(Icons.calendar_month),
            label: Text(fechaCorta(fechaIso(_fecha))),
          ),
          const SizedBox(height: 4),
          Text('Horario: lunes a sábado. Los domingos la papelería está cerrada.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          TextField(
            key: const Key('campoNotas'),
            controller: _notas,
            maxLength: 300,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notas (opcional)',
              hintText: 'Ej.: lista de 3.º de primaria, forrar cuadernos de azul',
            ),
          ),
          const SizedBox(height: 8),
          Text('Resumen', style: Theme.of(context).textTheme.titleMedium),
          for (final (p, n) in carrito.renglones)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Expanded(child: Text('$n × ${p.nombre}')),
                Text(formatoPesos(p.precioCentavos * n)),
              ]),
            ),
          const Divider(),
          TablaTotales(carrito.totales),
          const SizedBox(height: 8),
          Text('El pago se hace en tienda al recoger. El precio final lo confirma el sistema de la papelería.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('botonConfirmar'),
            onPressed: carrito.enviando ? null : _confirmar,
            child: carrito.enviando
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : const Text('Confirmar apartado'),
          ),
        ]),
      ),
    );
  }
}

class PantallaPedidoConfirmado extends StatelessWidget {
  final Pedido pedido;
  const PantallaPedidoConfirmado({super.key, required this.pedido});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.check_circle, size: 96, color: Color(0xFF15803D)),
            const SizedBox(height: 16),
            Text('¡Pedido apartado!', textAlign: TextAlign.center, style: tt.headlineSmall),
            const SizedBox(height: 8),
            Text('Folio', textAlign: TextAlign.center, style: tt.bodyMedium),
            Text(pedido.folio,
                key: const Key('textoFolio'),
                textAlign: TextAlign.center,
                style: tt.displaySmall!.copyWith(color: azulPE, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('Recógelo el ${fechaCorta(pedido.fechaRecogida)}.\nTotal a pagar en tienda: ${formatoPesos(pedido.totales.totalCentavos)}.',
                textAlign: TextAlign.center, style: tt.bodyLarge),
            const SizedBox(height: 8),
            Text('Te avisaremos en "Mis pedidos" cuando esté listo.', textAlign: TextAlign.center, style: tt.bodyMedium),
            const SizedBox(height: 32),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Ver mis pedidos')),
          ]),
        ),
      ),
    );
  }
}
