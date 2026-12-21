import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:punto_escolar_servidor/api.dart';
import 'package:punto_escolar_servidor/esquema.dart';
import 'package:punto_escolar_servidor/repositorio.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:test/test.dart';

/// Pruebas de integración: levantan el servidor HTTP real sobre una base
/// SQLite en memoria y lo consumen como lo haría la app.
void main() {
  late HttpServer srv;
  late Repositorio repo;
  late Uri base;

  setUp(() async {
    repo = Repositorio.abrir(':memory:', esquemaSql, pinPersonal: '2468');
    srv = await io.serve(crearApi(repo), InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${srv.port}');
  });
  tearDown(() => srv.close(force: true));

  Future<(int, dynamic)> llamar(String metodo, String ruta, {Object? cuerpo, String? token}) async {
    final req = http.Request(metodo, base.resolve(ruta));
    req.headers['content-type'] = 'application/json';
    if (token != null) req.headers['authorization'] = 'Bearer $token';
    if (cuerpo != null) req.body = cuerpo is String ? cuerpo : jsonEncode(cuerpo);
    final res = await http.Response.fromStream(await req.send());
    return (res.statusCode, jsonDecode(utf8.decode(res.bodyBytes)));
  }

  Future<String> cliente([String tel = '7221234567']) async {
    final (_, j) = await llamar('POST', '/api/clientes', cuerpo: {'nombre': 'Ana López', 'telefono': tel});
    return j['token'] as String;
  }

  Future<String> personal() async =>
      (await llamar('POST', '/api/personal/sesion', cuerpo: {'pin': '2468'})).$2['token'] as String;

  String manana() {
    var d = DateTime.now().add(const Duration(days: 1));
    if (d.weekday == DateTime.sunday) d = d.add(const Duration(days: 1));
    return d.toIso8601String().substring(0, 10);
  }

  test('salud y catálogo', () async {
    expect((await llamar('GET', '/api/salud')).$1, 200);
    final (e, cats) = await llamar('GET', '/api/categorias');
    expect(e, 200);
    expect((cats as List).length, 5);
    final (_, prods) = await llamar('GET', '/api/productos?categoria=1');
    expect((prods as List).length, 3);
    final (_, busq) = await llamar('GET', '/api/productos?q=compás');
    expect((busq as List).single['sku'], 'GEO-COMP');
  });

  test('registro: válido 201, teléfono inválido 400, JSON roto 400', () async {
    expect((await llamar('POST', '/api/clientes', cuerpo: {'nombre': 'Ana', 'telefono': '722 123 4567'})).$1, 201);
    final (e, j) = await llamar('POST', '/api/clientes', cuerpo: {'nombre': 'Ana', 'telefono': '12345'});
    expect(e, 400);
    expect(j['error'], contains('10 dígitos'));
    expect((await llamar('POST', '/api/clientes', cuerpo: '{no es json')).$1, 400);
  });

  test('flujo completo: pedido, IVA, inventario, estados', () async {
    final t = await cliente();
    final (e, p) = await llamar('POST', '/api/pedidos', token: t, cuerpo: {
      'partidas': [
        {'productoId': 1, 'cantidad': 2}, // 2 x 45.50
        {'productoId': 4, 'cantidad': 10}, // 10 x 6.50
      ],
      'fechaRecogida': manana(),
      'notas': 'Lista de 3.º de primaria',
    });
    expect(e, 201, reason: '$p');
    expect(p['folio'], 'PE-000001');
    expect(p['totalCentavos'], 15600); // 91.00 + 65.00
    expect(p['subtotalCentavos'] + p['ivaCentavos'], 15600);
    expect(p['subtotalCentavos'], 13448); // 156 / 1.16 = 134.48
    final (_, prods) = await llamar('GET', '/api/productos?q=profesional raya');
    expect(prods[0]['existencia'], 118); // 120 - 2

    final tp = await personal();
    for (final est in ['en_preparacion', 'listo', 'entregado']) {
      final (c, j) = await llamar('PATCH', '/api/pedidos/1/estado', token: tp, cuerpo: {'estado': est});
      expect(c, 200);
      expect(j['estado'], est);
    }
    // Estado final: ya no se puede cancelar.
    expect((await llamar('PATCH', '/api/pedidos/1/estado', token: tp, cuerpo: {'estado': 'cancelado'})).$1, 409);
  });

  test('el servidor ignora precios enviados por el cliente', () async {
    final t = await cliente();
    final (_, p) = await llamar('POST', '/api/pedidos', token: t, cuerpo: {
      'partidas': [
        {'productoId': 1, 'cantidad': 1, 'precioUnitarioCentavos': 1}
      ],
      'fechaRecogida': manana(),
    });
    expect(p['totalCentavos'], 4550);
  });

  test('existencias: sin stock 409 y la transacción se revierte', () async {
    final t = await cliente();
    final (e, j) = await llamar('POST', '/api/pedidos', token: t, cuerpo: {
      'partidas': [
        {'productoId': 1, 'cantidad': 1},
        {'productoId': 10, 'cantidad': 1}, // tijeras: existencia 0
      ],
      'fechaRecogida': manana(),
    });
    expect(e, 409);
    expect(j['error'], contains('Tijeras'));
    final (_, prods) = await llamar('GET', '/api/productos?q=profesional raya');
    expect(prods[0]['existencia'], 120, reason: 'no debe descontarse nada');
  });

  test('límites de cantidad y fecha', () async {
    final t = await cliente();
    Future<int> intento(int cant, String fecha) async => (await llamar('POST', '/api/pedidos',
            token: t, cuerpo: {'partidas': [{'productoId': 4, 'cantidad': cant}], 'fechaRecogida': fecha}))
        .$1;
    expect(await intento(50, manana()), 201); // límite superior permitido
    expect(await intento(51, manana()), 409);
    expect(await intento(0, manana()), 409);
    expect(await intento(1, '2020-01-01'), 400);
    expect(await intento(1, 'mañana'), 400);
  });

  test('seguridad: sin token 401, pedido ajeno 404, cliente no avanza estados', () async {
    expect((await llamar('GET', '/api/pedidos')).$1, 401);
    expect((await llamar('GET', '/api/pedidos', token: 'falso')).$1, 401);
    expect((await llamar('POST', '/api/personal/sesion', cuerpo: {'pin': '0000'})).$1, 401);
    final ta = await cliente('7221111111');
    final tb = await cliente('7222222222');
    await llamar('POST', '/api/pedidos', token: ta, cuerpo: {
      'partidas': [{'productoId': 2, 'cantidad': 1}],
      'fechaRecogida': manana()
    });
    expect((await llamar('GET', '/api/pedidos/1', token: tb)).$1, 404);
    expect(((await llamar('GET', '/api/pedidos', token: tb)).$2 as List), isEmpty);
    expect((await llamar('PATCH', '/api/pedidos/1/estado', token: ta, cuerpo: {'estado': 'listo'})).$1, 409);
  });

  test('cancelación del cliente regresa inventario', () async {
    final t = await cliente();
    await llamar('POST', '/api/pedidos', token: t, cuerpo: {
      'partidas': [{'productoId': 11, 'cantidad': 5}],
      'fechaRecogida': manana()
    });
    final (c, j) = await llamar('PATCH', '/api/pedidos/1/estado', token: t, cuerpo: {'estado': 'cancelado'});
    expect(c, 200);
    expect(j['estado'], 'cancelado');
    final (_, prods) = await llamar('GET', '/api/productos?q=geometría');
    expect(prods[0]['existencia'], 45);
  });
}
