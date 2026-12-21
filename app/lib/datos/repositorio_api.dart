import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:punto_escolar_core/punto_escolar_core.dart';

import 'repositorio.dart';

/// Implementación que consume la API REST del servidor de Punto Escolar.
class RepositorioApi implements RepositorioPE {
  final Uri base;
  final http.Client _http;
  static const _tiempoMax = Duration(seconds: 10);

  RepositorioApi(String url, {http.Client? cliente})
      : base = Uri.parse(url),
        _http = cliente ?? http.Client();

  Future<dynamic> _llamar(String metodo, String ruta,
      {Map<String, String>? query, Object? cuerpo, Sesion? sesion}) async {
    final uri = base.replace(path: ruta, queryParameters: query);
    final req = http.Request(metodo, uri)
      ..headers['content-type'] = 'application/json'
      ..headers['accept'] = 'application/json';
    if (sesion != null) req.headers['authorization'] = 'Bearer ${sesion.token}';
    if (cuerpo != null) req.body = jsonEncode(cuerpo);
    try {
      final res = await http.Response.fromStream(await _http.send(req).timeout(_tiempoMax));
      final datos = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
      if (res.statusCode >= 400) {
        throw ErrorPE(datos is Map && datos['error'] is String
            ? datos['error'] as String
            : 'Error ${res.statusCode} del servidor.');
      }
      return datos;
    } on TimeoutException {
      throw const ErrorPE('El servidor tardó demasiado en responder. Revisa tu conexión.');
    } on http.ClientException {
      throw const ErrorPE('No hay conexión con el servidor de la papelería.');
    }
  }

  @override
  Future<Sesion> registrarCliente(String nombre, String telefono) async => Sesion.fromJson(
      await _llamar('POST', '/api/clientes', cuerpo: {'nombre': nombre, 'telefono': telefono}));

  @override
  Future<Sesion> iniciarPersonal(String pin) async =>
      Sesion.fromJson(await _llamar('POST', '/api/personal/sesion', cuerpo: {'pin': pin}));

  @override
  Future<List<Categoria>> categorias() async => [
        for (final c in await _llamar('GET', '/api/categorias') as List)
          Categoria.fromJson(c as Map<String, dynamic>)
      ];

  @override
  Future<List<Producto>> productos({int? categoriaId, String? busqueda}) async => [
        for (final p in await _llamar('GET', '/api/productos', query: {
          if (categoriaId != null) 'categoria': '$categoriaId',
          if (busqueda != null && busqueda.isNotEmpty) 'q': busqueda,
        }) as List)
          Producto.fromJson(p as Map<String, dynamic>)
      ];

  @override
  Future<Pedido> crearPedido(Sesion s, Map<int, int> cantidades, String fechaRecogida, String notas) async =>
      Pedido.fromJson(await _llamar('POST', '/api/pedidos', sesion: s, cuerpo: {
        'partidas': [
          for (final e in cantidades.entries) {'productoId': e.key, 'cantidad': e.value}
        ],
        'fechaRecogida': fechaRecogida,
        'notas': notas,
      }));

  @override
  Future<List<Pedido>> pedidos(Sesion s, {EstadoPedido? estado}) async => [
        for (final p in await _llamar('GET', '/api/pedidos',
            sesion: s, query: estado == null ? null : {'estado': estado.clave}) as List)
          Pedido.fromJson(p as Map<String, dynamic>)
      ];

  @override
  Future<Pedido> cambiarEstado(Sesion s, int pedidoId, EstadoPedido nuevo) async => Pedido.fromJson(
      await _llamar('PATCH', '/api/pedidos/$pedidoId/estado', sesion: s, cuerpo: {'estado': nuevo.clave}));
}
