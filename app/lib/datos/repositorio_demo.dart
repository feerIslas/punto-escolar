import 'package:punto_escolar_core/punto_escolar_core.dart';

import 'repositorio.dart';

/// Implementación en memoria para el modo demostración y para las pruebas de
/// widgets. Aplica las mismas reglas del núcleo compartido que el servidor.
class RepositorioDemo implements RepositorioPE {
  final String pinPersonal;
  final Duration latencia;
  int _siguienteCliente = 1, _siguientePedido = 1;
  final Map<String, int> _clientesPorTel = {};
  final Map<int, String> _nombres = {};
  final List<Pedido> _pedidos = [];

  final List<Categoria> _categorias = const [
    Categoria(id: 1, nombre: 'Cuadernos'),
    Categoria(id: 2, nombre: 'Escritura'),
    Categoria(id: 3, nombre: 'Arte y manualidades'),
    Categoria(id: 4, nombre: 'Geometría'),
    Categoria(id: 5, nombre: 'Papel'),
  ];

  final List<Producto> _productos = [
    const Producto(id: 1, sku: 'CUA-PR100', nombre: 'Cuaderno profesional raya 100 hojas', categoriaId: 1, precioCentavos: 4550, existencia: 120),
    const Producto(id: 2, sku: 'CUA-PC100', nombre: 'Cuaderno profesional cuadro chico 100 hojas', categoriaId: 1, precioCentavos: 4550, existencia: 95),
    const Producto(id: 3, sku: 'CUA-IT100', nombre: 'Cuaderno italiano doble raya 100 hojas', categoriaId: 1, precioCentavos: 3290, existencia: 60),
    const Producto(id: 4, sku: 'ESC-LAP2', nombre: 'Lápiz grafito No. 2 (pieza)', categoriaId: 2, precioCentavos: 650, existencia: 400),
    const Producto(id: 5, sku: 'ESC-BOLA4', nombre: 'Bolígrafo punto mediano, 4 colores', categoriaId: 2, precioCentavos: 4800, existencia: 80),
    const Producto(id: 6, sku: 'ESC-GOMA', nombre: 'Goma blanca para lápiz', categoriaId: 2, precioCentavos: 700, existencia: 250),
    const Producto(id: 7, sku: 'ESC-SAC', nombre: 'Sacapuntas metálico', categoriaId: 2, precioCentavos: 900, existencia: 150),
    const Producto(id: 8, sku: 'ART-COL12', nombre: 'Colores de madera, caja con 12', categoriaId: 3, precioCentavos: 6900, existencia: 70),
    const Producto(id: 9, sku: 'ART-PEG40', nombre: 'Lápiz adhesivo 40 g', categoriaId: 3, precioCentavos: 3500, existencia: 90),
    const Producto(id: 10, sku: 'ART-TIJ', nombre: 'Tijeras escolares punta roma', categoriaId: 3, precioCentavos: 2900, existencia: 0),
    const Producto(id: 11, sku: 'GEO-JGO', nombre: 'Juego de geometría 4 piezas', categoriaId: 4, precioCentavos: 5200, existencia: 45),
    const Producto(id: 12, sku: 'GEO-COMP', nombre: 'Compás de precisión', categoriaId: 4, precioCentavos: 7500, existencia: 30),
    const Producto(id: 13, sku: 'PAP-BOND100', nombre: 'Hojas blancas tamaño carta, paquete con 100', categoriaId: 5, precioCentavos: 5900, existencia: 55),
    const Producto(id: 14, sku: 'PAP-IRIS50', nombre: 'Papel iris, paquete con 50', categoriaId: 5, precioCentavos: 4200, existencia: 40),
  ];

  RepositorioDemo({required this.pinPersonal, this.latencia = const Duration(milliseconds: 250)});

  Future<void> _espera() => Future.delayed(latencia);

  @override
  Future<Sesion> registrarCliente(String nombre, String telefono) async {
    await _espera();
    final err = validarNombre(nombre) ?? validarTelefono(telefono);
    if (err != null) throw ErrorPE(err);
    final tel = normalizarTelefono(telefono);
    final id = _clientesPorTel.putIfAbsent(tel, () => _siguienteCliente++);
    _nombres[id] = nombre.trim();
    return Sesion(token: 'demo-$id', rol: 'cliente', clienteId: id, nombre: nombre.trim());
  }

  @override
  Future<Sesion> iniciarPersonal(String pin) async {
    await _espera();
    if (pin != pinPersonal) throw const ErrorPE('PIN incorrecto.');
    return const Sesion(token: 'demo-personal', rol: 'personal', nombre: 'Personal de mostrador');
  }

  @override
  Future<List<Categoria>> categorias() async {
    await _espera();
    return _categorias;
  }

  @override
  Future<List<Producto>> productos({int? categoriaId, String? busqueda}) async {
    await _espera();
    final q = busqueda?.trim().toLowerCase() ?? '';
    return _productos
        .where((p) => categoriaId == null || p.categoriaId == categoriaId)
        .where((p) => q.isEmpty || p.nombre.toLowerCase().contains(q))
        .toList()
      // Mismo orden que el servidor: categoría y nombre.
      ..sort((a, b) => a.categoriaId != b.categoriaId
          ? a.categoriaId.compareTo(b.categoriaId)
          : a.nombre.compareTo(b.nombre));
  }

  @override
  Future<Pedido> crearPedido(Sesion s, Map<int, int> cantidades, String fechaRecogida, String notas) async {
    await _espera();
    if (cantidades.isEmpty) throw const ErrorPE('El pedido no tiene productos.');
    final errFecha = validarFechaRecogida(DateTime.parse(fechaRecogida), DateTime.now());
    if (errFecha != null) throw ErrorPE(errFecha);
    final partidas = <Partida>[];
    for (final e in cantidades.entries) {
      final p = _productos.firstWhere((x) => x.id == e.key);
      final err = validarCantidad(e.value, p.existencia);
      if (err != null) throw ErrorPE('${p.nombre}: $err');
      partidas.add(Partida(productoId: p.id, nombre: p.nombre, cantidad: e.value, precioUnitarioCentavos: p.precioCentavos));
    }
    for (final pa in partidas) {
      _ajustarExistencia(pa.productoId, -pa.cantidad);
    }
    final id = _siguientePedido++;
    final pedido = Pedido(
      id: id,
      folio: Pedido.folioDesdeId(id),
      clienteId: s.clienteId!,
      clienteNombre: _nombres[s.clienteId] ?? s.nombre,
      estado: EstadoPedido.recibido,
      creado: DateTime.now().toUtc(),
      fechaRecogida: fechaRecogida,
      notas: notas.trim(),
      partidas: partidas,
      totales: DesgloseIva.desdeTotal(partidas.fold(0, (a, p) => a + p.importeCentavos)),
    );
    _pedidos.insert(0, pedido);
    return pedido;
  }

  void _ajustarExistencia(int productoId, int delta) {
    final i = _productos.indexWhere((x) => x.id == productoId);
    _productos[i] = _productos[i].copyWith(existencia: _productos[i].existencia + delta);
  }

  @override
  Future<List<Pedido>> pedidos(Sesion s, {EstadoPedido? estado}) async {
    await _espera();
    return _pedidos
        .where((p) => s.esPersonal || p.clienteId == s.clienteId)
        .where((p) => estado == null || p.estado == estado)
        .toList();
  }

  @override
  Future<Pedido> cambiarEstado(Sesion s, int pedidoId, EstadoPedido nuevo) async {
    await _espera();
    final i = _pedidos.indexWhere((p) => p.id == pedidoId && (s.esPersonal || p.clienteId == s.clienteId));
    if (i < 0) throw const ErrorPE('Pedido no encontrado.');
    final p = _pedidos[i];
    if (!transicionPermitida(p.estado, nuevo, esPersonal: s.esPersonal)) {
      throw ErrorPE('No se puede pasar de "${p.estado.etiqueta}" a "${nuevo.etiqueta}".');
    }
    if (nuevo == EstadoPedido.cancelado) {
      for (final pa in p.partidas) {
        _ajustarExistencia(pa.productoId, pa.cantidad);
      }
    }
    final actualizado = Pedido.fromJson({...p.toJson(), 'estado': nuevo.clave});
    _pedidos[i] = actualizado;
    return actualizado;
  }
}
