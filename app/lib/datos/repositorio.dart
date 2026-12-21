import 'package:punto_escolar_core/punto_escolar_core.dart';

/// Contrato de acceso a datos (patrón Repositorio). Las pantallas y los
/// view models dependen de esta interfaz, no de HTTP ni de SQLite, así que
/// la fuente de datos se puede cambiar sin tocar la interfaz de usuario.
abstract interface class RepositorioPE {
  Future<Sesion> registrarCliente(String nombre, String telefono);
  Future<Sesion> iniciarPersonal(String pin);
  Future<List<Categoria>> categorias();
  Future<List<Producto>> productos({int? categoriaId, String? busqueda});
  Future<Pedido> crearPedido(Sesion s, Map<int, int> cantidades, String fechaRecogida, String notas);
  Future<List<Pedido>> pedidos(Sesion s, {EstadoPedido? estado});
  Future<Pedido> cambiarEstado(Sesion s, int pedidoId, EstadoPedido nuevo);
}

/// Error presentable al usuario (mensaje en español que viene del servidor
/// o de la validación local).
class ErrorPE implements Exception {
  final String mensaje;
  const ErrorPE(this.mensaje);
  @override
  String toString() => mensaje;
}
