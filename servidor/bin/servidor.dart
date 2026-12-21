import 'dart:io';

import 'package:punto_escolar_servidor/api.dart';
import 'package:punto_escolar_servidor/esquema.dart';
import 'package:punto_escolar_servidor/repositorio.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Punto de entrada. Variables de entorno:
///   PE_PUERTO (8080), PE_BD (punto_escolar.db), PE_PIN_PERSONAL (obligatorio).
Future<void> main() async {
  final pin = Platform.environment['PE_PIN_PERSONAL'];
  if (pin == null || pin.length < 4) {
    stderr.writeln('Define PE_PIN_PERSONAL (mínimo 4 dígitos) antes de iniciar.');
    exit(64);
  }
  final repo = Repositorio.abrir(Platform.environment['PE_BD'] ?? 'punto_escolar.db', esquemaSql,
      pinPersonal: pin);
  final puerto = int.parse(Platform.environment['PE_PUERTO'] ?? '8080');
  final handler = const Pipeline().addMiddleware(logRequests()).addHandler(crearApi(repo));
  final srv = await io.serve(handler, InternetAddress.anyIPv4, puerto);
  print('API de Punto Escolar escuchando en http://${srv.address.host}:${srv.port}');
}
