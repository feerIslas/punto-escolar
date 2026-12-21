import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../tema.dart';

/// Etiqueta de estado con ícono, texto y color.
class ChipEstado extends StatelessWidget {
  final EstadoPedido estado;
  const ChipEstado(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = colorEstado(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(iconoEstado(estado), size: 16, color: c),
        const SizedBox(width: 4),
        Text(estado.etiqueta, style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12)),
      ]),
    );
  }
}

/// Bloque de totales con el IVA desglosado.
class TablaTotales extends StatelessWidget {
  final DesgloseIva totales;
  const TablaTotales(this.totales, {super.key});

  @override
  Widget build(BuildContext context) {
    Widget fila(String a, int c, {bool fuerte = false}) {
      final st = fuerte
          ? Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold)
          : Theme.of(context).textTheme.bodyMedium;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [Expanded(child: Text(a, style: st)), Text(formatoPesos(c), style: st)]),
      );
    }

    return Column(children: [
      fila('Subtotal (sin IVA)', totales.subtotalCentavos),
      fila('IVA ($tasaIvaPorcentaje %)', totales.ivaCentavos),
      const Divider(),
      fila('Total a pagar en tienda', totales.totalCentavos, fuerte: true),
    ]);
  }
}

/// Estado vacío o de error con acción para reintentar.
class MensajeCentral extends StatelessWidget {
  final IconData icono;
  final String texto;
  final VoidCallback? reintentar;
  const MensajeCentral({super.key, required this.icono, required this.texto, this.reintentar});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icono, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(texto, textAlign: TextAlign.center),
            if (reintentar != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(onPressed: reintentar, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
            ],
          ]),
        ),
      );
}

void avisar(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ));
}
