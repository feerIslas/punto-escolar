import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../datos/repositorio.dart';

/// Lista de pedidos: del cliente (sus pedidos) o del personal (todos).
class PedidosVM extends ChangeNotifier {
  final RepositorioPE _repo;
  List<Pedido> pedidos = [];
  EstadoPedido? filtro;
  bool cargando = false;
  String? error;

  PedidosVM(this._repo);

  /// Limpia lista y filtro al cambiar de usuario, para que el filtro del
  /// panel del personal no se herede a la sesión de un cliente.
  void reiniciar() {
    pedidos = [];
    filtro = null;
    error = null;
    notifyListeners();
  }

  Future<void> cargar(Sesion s) async {
    cargando = true;
    error = null;
    notifyListeners();
    try {
      pedidos = await _repo.pedidos(s, estado: filtro);
    } on ErrorPE catch (e) {
      error = e.mensaje;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  void filtrar(Sesion s, EstadoPedido? estado) {
    filtro = estado;
    cargar(s);
  }

  /// Cambia el estado y reemplaza el pedido en la lista. Devuelve el error, si hubo.
  Future<String?> cambiarEstado(Sesion s, Pedido p, EstadoPedido nuevo) async {
    try {
      final act = await _repo.cambiarEstado(s, p.id, nuevo);
      final i = pedidos.indexWhere((x) => x.id == p.id);
      if (i >= 0) {
        if (filtro != null && act.estado != filtro) {
          pedidos.removeAt(i);
        } else {
          pedidos[i] = act;
        }
      }
      notifyListeners();
      return null;
    } on ErrorPE catch (e) {
      return e.mensaje;
    }
  }
}
