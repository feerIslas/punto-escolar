import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../../estado/alcance.dart';
import '../componentes/comunes.dart';
import '../tema.dart';

/// Pantalla 4 (cliente) y 5 (personal): lista de pedidos con su estado.
/// Con [modoPersonal] muestra todos los pedidos, filtros y acciones del mostrador.
class PantallaPedidos extends StatefulWidget {
  final bool modoPersonal;
  const PantallaPedidos({super.key, this.modoPersonal = false});
  @override
  State<PantallaPedidos> createState() => _PantallaPedidosState();
}

class _PantallaPedidosState extends State<PantallaPedidos> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recargar());
  }

  Future<void> _recargar() {
    final a = Alcance.de(context);
    return a.pedidos.cargar(a.sesion.sesion!);
  }

  @override
  Widget build(BuildContext context) {
    final a = Alcance.de(context);
    final vm = a.pedidos;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Column(children: [
        if (widget.modoPersonal)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                for (final e in <EstadoPedido?>[null, ...EstadoPedido.values])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(e?.etiqueta ?? 'Todos'),
                      selected: vm.filtro == e,
                      onSelected: (_) => vm.filtrar(a.sesion.sesion!, e),
                    ),
                  ),
              ],
            ),
          ),
        if (vm.cargando) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: vm.error != null
              ? MensajeCentral(icono: Icons.wifi_off, texto: vm.error!, reintentar: _recargar)
              : RefreshIndicator(
                  onRefresh: _recargar,
                  child: vm.pedidos.isEmpty && !vm.cargando
                      ? ListView(children: const [
                          SizedBox(height: 80),
                          MensajeCentral(icono: Icons.receipt_long_outlined, texto: 'Aún no hay pedidos.'),
                        ])
                      : ListView.separated(
                          padding: const EdgeInsets.all(12),
                          itemCount: vm.pedidos.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) => _TarjetaPedido(vm.pedidos[i], modoPersonal: widget.modoPersonal),
                        ),
                ),
        ),
      ]),
    );
  }
}

class _TarjetaPedido extends StatelessWidget {
  final Pedido p;
  final bool modoPersonal;
  const _TarjetaPedido(this.p, {required this.modoPersonal});

  Future<void> _mover(BuildContext context, EstadoPedido nuevo) async {
    final a = Alcance.de(context);
    if (nuevo == EstadoPedido.cancelado) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('¿Cancelar ${p.folio}?'),
          content: const Text('Las piezas regresarán al inventario.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí, cancelar')),
          ],
        ),
      );
      if (ok != true) return;
    }
    final err = await a.pedidos.cambiarEstado(a.sesion.sesion!, p, nuevo);
    if (!context.mounted) return;
    if (err != null) {
      avisar(context, err, error: true);
    } else {
      avisar(context, '${p.folio}: ${nuevo.etiqueta}');
      if (nuevo == EstadoPedido.cancelado) a.catalogo.cargar(); // refleja el inventario devuelto
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sig = siguienteEstado(p.estado);
    final puedeCancelar =
        transicionPermitida(p.estado, EstadoPedido.cancelado, esPersonal: modoPersonal);
    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        key: PageStorageKey(p.id),
        title: Wrap(
          spacing: 8,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(p.folio, style: tt.titleMedium!.copyWith(fontWeight: FontWeight.bold)),
            ChipEstado(p.estado),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text([
            if (modoPersonal) p.clienteNombre,
            'Recoge: ${fechaCorta(p.fechaRecogida)}',
            formatoPesos(p.totales.totalCentavos),
          ].join(' · ')),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final pa in p.partidas)
            Row(children: [
              Expanded(child: Text('${pa.cantidad} × ${pa.nombre}')),
              Text(formatoPesos(pa.importeCentavos)),
            ]),
          if (p.notas.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Notas: ${p.notas}', style: tt.bodySmall!.copyWith(fontStyle: FontStyle.italic)),
          ],
          const Divider(),
          TablaTotales(p.totales),
          const SizedBox(height: 8),
          if (modoPersonal && sig != null)
            FilledButton.icon(
              key: Key('avanzar-${p.id}'),
              onPressed: () => _mover(context, sig),
              icon: Icon(iconoEstado(sig)),
              label: Text('Marcar como "${sig.etiqueta}"'),
            ),
          if (puedeCancelar)
            TextButton.icon(
              key: Key('cancelar-${p.id}'),
              onPressed: () => _mover(context, EstadoPedido.cancelado),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancelar pedido'),
              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            ),
        ],
      ),
    );
  }
}
