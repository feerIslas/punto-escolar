import 'package:material_ui/material_ui.dart';

import '../datos/repositorio.dart';
import 'carrito_vm.dart';
import 'catalogo_vm.dart';
import 'pedidos_vm.dart';
import 'sesion_vm.dart';

/// Inyección de dependencias sencilla: pone los view models al alcance de
/// cualquier pantalla con `Alcance.de(context)`.
class Alcance extends InheritedWidget {
  final RepositorioPE repo;
  final SesionVM sesion;
  final CatalogoVM catalogo;
  final CarritoVM carrito;
  final PedidosVM pedidos;

  const Alcance({
    super.key,
    required this.repo,
    required this.sesion,
    required this.catalogo,
    required this.carrito,
    required this.pedidos,
    required super.child,
  });

  static Alcance de(BuildContext context) =>
      context.getInheritedWidgetOfExactType<Alcance>()!;

  @override
  bool updateShouldNotify(Alcance oldWidget) => false;
}
