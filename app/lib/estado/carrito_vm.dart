import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../datos/almacen_local.dart';
import '../datos/repositorio.dart';

/// Carrito de compra. Se guarda en el dispositivo en cada cambio.
class CarritoVM extends ChangeNotifier {
  final RepositorioPE _repo;
  final AlmacenLocal _almacen;
  final Map<int, (Producto, int)> _renglones = {};
  bool enviando = false;

  CarritoVM(this._repo, this._almacen) {
    for (final r in _almacen.leerCarrito()) {
      _renglones[r.$1.id] = r;
    }
  }

  List<(Producto, int)> get renglones => _renglones.values.toList();
  int get piezas => _renglones.values.fold(0, (a, r) => a + r.$2);
  bool get vacio => _renglones.isEmpty;
  int cantidadDe(int productoId) => _renglones[productoId]?.$2 ?? 0;

  DesgloseIva get totales =>
      DesgloseIva.desdeTotal(_renglones.values.fold(0, (a, r) => a + r.$1.precioCentavos * r.$2));

  /// Devuelve un mensaje de error si la cantidad no es válida.
  String? fijar(Producto p, int cantidad) {
    if (cantidad <= 0) {
      _renglones.remove(p.id);
    } else {
      final err = validarCantidad(cantidad, p.existencia);
      if (err != null) return err;
      _renglones[p.id] = (p, cantidad);
    }
    _almacen.guardarCarrito(renglones);
    notifyListeners();
    return null;
  }

  String? agregar(Producto p) => fijar(p, cantidadDe(p.id) + 1);

  void vaciar() {
    _renglones.clear();
    _almacen.guardarCarrito([]);
    notifyListeners();
  }

  /// Envía el pedido al servidor. El servidor recalcula precios y existencias.
  Future<Pedido> confirmar(Sesion s, DateTime fechaRecogida, String notas) async {
    enviando = true;
    notifyListeners();
    try {
      final pedido = await _repo.crearPedido(
          s, {for (final r in _renglones.values) r.$1.id: r.$2}, fechaIso(fechaRecogida), notas);
      vaciar();
      return pedido;
    } finally {
      enviando = false;
      notifyListeners();
    }
  }
}
