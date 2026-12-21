import 'package:material_ui/material_ui.dart';

import '../../estado/alcance.dart';
import 'carrito.dart';
import 'catalogo.dart';
import 'pedidos.dart';

/// Contenedor principal del cliente con barra de navegación inferior.
class PantallaInicioCliente extends StatefulWidget {
  const PantallaInicioCliente({super.key});
  @override
  State<PantallaInicioCliente> createState() => _PantallaInicioClienteState();
}

class _PantallaInicioClienteState extends State<PantallaInicioCliente> {
  int _indice = 0;

  @override
  Widget build(BuildContext context) {
    final a = Alcance.de(context);
    final titulos = ['Catálogo', 'Mi carrito', 'Mis pedidos'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titulos[_indice]),
        actions: [
          IconButton(tooltip: 'Cerrar sesión', onPressed: a.sesion.salir, icon: const Icon(Icons.logout)),
        ],
      ),
      body: IndexedStack(index: _indice, children: [
        const PantallaCatalogo(),
        PantallaCarrito(
          irACatalogo: () => setState(() => _indice = 0),
          irAPedidos: () {
            setState(() => _indice = 2);
            a.pedidos.cargar(a.sesion.sesion!);
            a.catalogo.cargar(); // existencias actualizadas
          },
        ),
        _indice == 2 ? const PantallaPedidos() : const SizedBox.shrink(),
      ]),
      bottomNavigationBar: ListenableBuilder(
        listenable: a.carrito,
        builder: (_, _) => NavigationBar(
          selectedIndex: _indice,
          onDestinationSelected: (i) => setState(() => _indice = i),
          destinations: [
            const NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Catálogo'),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: a.carrito.piezas > 0,
                label: Text('${a.carrito.piezas}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              label: 'Carrito',
            ),
            const NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Mis pedidos'),
          ],
        ),
      ),
    );
  }
}

/// Panel del personal de mostrador.
class PantallaPanelPersonal extends StatelessWidget {
  const PantallaPanelPersonal({super.key});
  @override
  Widget build(BuildContext context) {
    final a = Alcance.de(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de pedidos'),
        actions: [IconButton(tooltip: 'Cerrar sesión', onPressed: a.sesion.salir, icon: const Icon(Icons.logout))],
      ),
      body: const PantallaPedidos(modoPersonal: true),
    );
  }
}
