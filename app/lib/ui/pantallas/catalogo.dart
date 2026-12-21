import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../../estado/alcance.dart';
import '../componentes/comunes.dart';
import '../tema.dart';

/// Pantalla 2: catálogo con búsqueda y filtro por categoría.
class PantallaCatalogo extends StatefulWidget {
  const PantallaCatalogo({super.key});
  @override
  State<PantallaCatalogo> createState() => _PantallaCatalogoState();
}

class _PantallaCatalogoState extends State<PantallaCatalogo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = Alcance.de(context).catalogo;
      if (vm.productos.isEmpty) vm.cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = Alcance.de(context);
    final vm = a.catalogo;
    return ListenableBuilder(
      listenable: Listenable.merge([vm, a.carrito]),
      builder: (context, _) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            key: const Key('campoBuscar'),
            onChanged: vm.buscar,
            decoration: const InputDecoration(
              hintText: 'Buscar producto…',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip('Todo', vm.categoriaId == null, () => vm.elegirCategoria(null)),
              for (final c in vm.categorias) _chip(c.nombre, vm.categoriaId == c.id, () => vm.elegirCategoria(c.id)),
            ],
          ),
        ),
        if (vm.cargando) const LinearProgressIndicator(minHeight: 2),
        Expanded(child: _lista(context)),
      ]),
    );
  }

  Widget _chip(String t, bool sel, VoidCallback f) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ChoiceChip(label: Text(t), selected: sel, onSelected: (_) => f()),
      );

  Widget _lista(BuildContext context) {
    final a = Alcance.de(context);
    final vm = a.catalogo;
    if (vm.error != null) {
      return MensajeCentral(icono: Icons.wifi_off, texto: vm.error!, reintentar: vm.cargar);
    }
    if (!vm.cargando && vm.productos.isEmpty) {
      return const MensajeCentral(icono: Icons.search_off, texto: 'No encontramos productos con ese filtro.');
    }
    // Diseño adaptable: en teléfonos, una columna; en tabletas (≥ 700 px de
    // ancho), una cuadrícula para aprovechar el espacio.
    return RefreshIndicator(
      onRefresh: vm.cargar,
      child: LayoutBuilder(
        builder: (context, c) => c.maxWidth >= 700
            ? GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 420, mainAxisExtent: 118, crossAxisSpacing: 8, mainAxisSpacing: 8),
                itemCount: vm.productos.length,
                itemBuilder: (context, i) => _TarjetaProducto(vm.productos[i]),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                itemCount: vm.productos.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) => _TarjetaProducto(vm.productos[i]),
              ),
      ),
    );
  }
}

class _TarjetaProducto extends StatelessWidget {
  final Producto p;
  const _TarjetaProducto(this.p);

  @override
  Widget build(BuildContext context) {
    final a = Alcance.de(context);
    final cant = a.carrito.cantidadDe(p.id);
    final tt = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: azulPE.withValues(alpha: 0.08),
            child: Icon(_icono(p.categoriaId), color: azulPE),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.nombre, style: tt.titleSmall),
              const SizedBox(height: 2),
              Text(a.catalogo.nombreCategoria(p.categoriaId), style: tt.bodySmall),
              const SizedBox(height: 4),
              // Wrap en lugar de Row: en pantallas angostas la existencia baja de
              // renglón en vez de desbordarse (error corregido en las pruebas).
              Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(formatoPesos(p.precioCentavos), style: tt.titleMedium!.copyWith(color: azulPE, fontWeight: FontWeight.bold)),
                Text(p.disponible ? '${p.existencia} disponibles' : 'Agotado',
                    style: tt.bodySmall!.copyWith(color: p.disponible ? Colors.black54 : Colors.red.shade700)),
              ]),
            ]),
          ),
          if (cant == 0)
            IconButton.filled(
              key: Key('agregar-${p.id}'),
              tooltip: 'Agregar ${p.nombre} al carrito',
              onPressed: p.disponible ? () => _cambiar(context, cant + 1) : null,
              icon: const Icon(Icons.add_shopping_cart),
            )
          else
            Selector(cantidad: cant, alCambiar: (n) => _cambiar(context, n)),
        ]),
      ),
    );
  }

  void _cambiar(BuildContext context, int n) {
    final err = Alcance.de(context).carrito.fijar(p, n);
    if (err != null) avisar(context, err, error: true);
  }

  static IconData _icono(int cat) => switch (cat) {
        1 => Icons.menu_book_outlined,
        2 => Icons.edit_outlined,
        3 => Icons.palette_outlined,
        4 => Icons.architecture,
        _ => Icons.description_outlined,
      };
}

/// Control − cantidad + reutilizado en catálogo y carrito.
class Selector extends StatelessWidget {
  final int cantidad;
  final ValueChanged<int> alCambiar;
  const Selector({super.key, required this.cantidad, required this.alCambiar});

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
            tooltip: 'Quitar uno', onPressed: () => alCambiar(cantidad - 1), icon: const Icon(Icons.remove_circle_outline)),
        Text('$cantidad', style: Theme.of(context).textTheme.titleMedium),
        IconButton(tooltip: 'Agregar uno', onPressed: () => alCambiar(cantidad + 1), icon: const Icon(Icons.add_circle_outline)),
      ]);
}
