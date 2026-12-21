import 'dart:convert';

import 'package:punto_escolar_core/punto_escolar_core.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'repositorio.dart';

const _json = {'content-type': 'application/json; charset=utf-8'};

Response _ok(Object cuerpo, {int estado = 200}) =>
    Response(estado, body: jsonEncode(cuerpo), headers: _json);

Response _error(int estado, String mensaje) =>
    Response(estado, body: jsonEncode({'error': mensaje}), headers: _json);

/// Construye el manejador HTTP completo de la API.
Handler crearApi(Repositorio repo) {
  final r = Router();

  Future<Map<String, dynamic>> leerJson(Request req) async {
    try {
      final datos = jsonDecode(await req.readAsString());
      if (datos is Map<String, dynamic>) return datos;
    } on FormatException {
      // se responde abajo
    }
    throw ErrorApi(400, 'El cuerpo debe ser un objeto JSON válido.');
  }

  Sesion autenticar(Request req) {
    final h = req.headers['authorization'] ?? '';
    if (!h.startsWith('Bearer ')) throw ErrorApi(401, 'Falta el token de sesión.');
    final s = repo.sesionPorToken(h.substring(7));
    if (s == null) throw ErrorApi(401, 'Sesión inválida o vencida.');
    return s;
  }

  r.get('/api/salud', (Request _) => _ok({'estado': 'ok', 'version': '1.0.0'}));

  r.post('/api/clientes', (Request req) async {
    final j = await leerJson(req);
    final s = repo.registrarCliente('${j['nombre'] ?? ''}', '${j['telefono'] ?? ''}');
    return _ok(s.toJson(), estado: 201);
  });

  r.post('/api/personal/sesion', (Request req) async {
    final j = await leerJson(req);
    return _ok(repo.iniciarPersonal('${j['pin'] ?? ''}').toJson(), estado: 201);
  });

  r.get('/api/categorias', (Request _) => _ok(repo.categorias().map((c) => c.toJson()).toList()));

  r.get('/api/productos', (Request req) {
    final cat = int.tryParse(req.url.queryParameters['categoria'] ?? '');
    final q = req.url.queryParameters['q'];
    return _ok(repo.productos(categoriaId: cat, busqueda: q).map((p) => p.toJson()).toList());
  });

  r.post('/api/pedidos', (Request req) async {
    final s = autenticar(req);
    final j = await leerJson(req);
    final lista = j['partidas'];
    if (lista is! List) throw ErrorApi(400, 'Faltan las partidas del pedido.');
    final renglones = <({int productoId, int cantidad})>[];
    for (final p in lista) {
      if (p is! Map || p['productoId'] is! int || p['cantidad'] is! int) {
        throw ErrorApi(400, 'Cada partida necesita productoId y cantidad enteros.');
      }
      renglones.add((productoId: p['productoId'] as int, cantidad: p['cantidad'] as int));
    }
    final pedido = repo.crearPedido(
        s, renglones, '${j['fechaRecogida'] ?? ''}', '${j['notas'] ?? ''}');
    return _ok(pedido.toJson(), estado: 201);
  });

  r.get('/api/pedidos', (Request req) {
    final s = autenticar(req);
    final e = req.url.queryParameters['estado'];
    final estado = e == null ? null : EstadoPedido.desdeClave(e);
    return _ok(repo.pedidos(s, estado: estado).map((p) => p.toJson()).toList());
  });

  r.get('/api/pedidos/<id|[0-9]+>', (Request req, String id) {
    final s = autenticar(req);
    return _ok(repo.pedido(s, int.parse(id)).toJson());
  });

  r.patch('/api/pedidos/<id|[0-9]+>/estado', (Request req, String id) async {
    final s = autenticar(req);
    final j = await leerJson(req);
    final nuevo = EstadoPedido.desdeClave('${j['estado'] ?? ''}');
    return _ok(repo.cambiarEstado(s, int.parse(id), nuevo).toJson());
  });

  r.all('/<ignorado|.*>', (Request _) => _error(404, 'Ruta no encontrada.'));

  return const Pipeline()
      .addMiddleware(_cors())
      .addMiddleware(_errores())
      .addHandler(r.call);
}

/// Convierte las excepciones en respuestas JSON con el código adecuado.
Middleware _errores() => (inner) => (req) async {
      try {
        return await inner(req);
      } on ErrorApi catch (e) {
        return _error(e.estadoHttp, e.mensaje);
      } on FormatException catch (e) {
        return _error(400, e.message);
      } catch (e, st) {
        print('Error no controlado: $e\n$st');
        return _error(500, 'Error interno del servidor.');
      }
    };

/// Permite que la versión web de la app consuma la API desde otro origen.
Middleware _cors() {
  const h = {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'GET, POST, PATCH, OPTIONS',
    'access-control-allow-headers': 'content-type, authorization',
  };
  return (inner) => (req) async {
        if (req.method == 'OPTIONS') return Response.ok('', headers: h);
        final res = await inner(req);
        return res.change(headers: h);
      };
}
