/// Modelos de datos que viajan entre la app y el servidor en formato JSON.
library;

import 'dinero.dart';
import 'estado_pedido.dart';

class Categoria {
  final int id;
  final String nombre;
  const Categoria({required this.id, required this.nombre});

  factory Categoria.fromJson(Map<String, dynamic> j) =>
      Categoria(id: j['id'] as int, nombre: j['nombre'] as String);
  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre};
}

class Producto {
  final int id;
  final String sku;
  final String nombre;
  final int categoriaId;
  final int precioCentavos; // incluye IVA
  final int existencia;

  const Producto({
    required this.id,
    required this.sku,
    required this.nombre,
    required this.categoriaId,
    required this.precioCentavos,
    required this.existencia,
  });

  bool get disponible => existencia > 0;

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
        id: j['id'] as int,
        sku: j['sku'] as String,
        nombre: j['nombre'] as String,
        categoriaId: j['categoriaId'] as int,
        precioCentavos: j['precioCentavos'] as int,
        existencia: j['existencia'] as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sku': sku,
        'nombre': nombre,
        'categoriaId': categoriaId,
        'precioCentavos': precioCentavos,
        'existencia': existencia,
      };

  Producto copyWith({int? existencia}) => Producto(
        id: id,
        sku: sku,
        nombre: nombre,
        categoriaId: categoriaId,
        precioCentavos: precioCentavos,
        existencia: existencia ?? this.existencia,
      );
}

/// Renglón de un pedido. El precio se congela al momento de la compra.
class Partida {
  final int productoId;
  final String nombre;
  final int cantidad;
  final int precioUnitarioCentavos;

  const Partida({
    required this.productoId,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitarioCentavos,
  });

  int get importeCentavos => cantidad * precioUnitarioCentavos;

  factory Partida.fromJson(Map<String, dynamic> j) => Partida(
        productoId: j['productoId'] as int,
        nombre: j['nombre'] as String,
        cantidad: j['cantidad'] as int,
        precioUnitarioCentavos: j['precioUnitarioCentavos'] as int,
      );

  Map<String, dynamic> toJson() => {
        'productoId': productoId,
        'nombre': nombre,
        'cantidad': cantidad,
        'precioUnitarioCentavos': precioUnitarioCentavos,
      };
}

class Pedido {
  final int id;
  final String folio;
  final int clienteId;
  final String clienteNombre;
  final EstadoPedido estado;
  final DateTime creado;
  final String fechaRecogida; // AAAA-MM-DD
  final String notas;
  final List<Partida> partidas;
  final DesgloseIva totales;

  const Pedido({
    required this.id,
    required this.folio,
    required this.clienteId,
    required this.clienteNombre,
    required this.estado,
    required this.creado,
    required this.fechaRecogida,
    required this.notas,
    required this.partidas,
    required this.totales,
  });

  /// Folio legible a partir del id: 7 -> "PE-000007".
  static String folioDesdeId(int id) => 'PE-${id.toString().padLeft(6, '0')}';

  factory Pedido.fromJson(Map<String, dynamic> j) => Pedido(
        id: j['id'] as int,
        folio: j['folio'] as String,
        clienteId: j['clienteId'] as int,
        clienteNombre: j['clienteNombre'] as String,
        estado: EstadoPedido.desdeClave(j['estado'] as String),
        creado: DateTime.parse(j['creado'] as String),
        fechaRecogida: j['fechaRecogida'] as String,
        notas: (j['notas'] as String?) ?? '',
        partidas: (j['partidas'] as List)
            .map((p) => Partida.fromJson(p as Map<String, dynamic>))
            .toList(),
        totales: DesgloseIva(
          j['subtotalCentavos'] as int,
          j['ivaCentavos'] as int,
          j['totalCentavos'] as int,
        ),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'folio': folio,
        'clienteId': clienteId,
        'clienteNombre': clienteNombre,
        'estado': estado.clave,
        'creado': creado.toUtc().toIso8601String(),
        'fechaRecogida': fechaRecogida,
        'notas': notas,
        'partidas': partidas.map((p) => p.toJson()).toList(),
        'subtotalCentavos': totales.subtotalCentavos,
        'ivaCentavos': totales.ivaCentavos,
        'totalCentavos': totales.totalCentavos,
      };
}

/// Sesión devuelta por el servidor al registrarse o al entrar como personal.
class Sesion {
  final String token;
  final String rol; // 'cliente' | 'personal'
  final int? clienteId;
  final String nombre;

  const Sesion({required this.token, required this.rol, this.clienteId, required this.nombre});

  bool get esPersonal => rol == 'personal';

  factory Sesion.fromJson(Map<String, dynamic> j) => Sesion(
        token: j['token'] as String,
        rol: j['rol'] as String,
        clienteId: j['clienteId'] as int?,
        nombre: j['nombre'] as String,
      );

  Map<String, dynamic> toJson() =>
      {'token': token, 'rol': rol, 'clienteId': clienteId, 'nombre': nombre};
}
