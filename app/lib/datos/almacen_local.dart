import 'dart:convert';

import 'package:punto_escolar_core/punto_escolar_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistencia local en el dispositivo (SharedPreferences: archivo XML en
/// Android, NSUserDefaults en iOS, localStorage en web). Guarda la sesión y
/// el carrito para que no se pierdan al cerrar la app.
class AlmacenLocal {
  static const _kSesion = 'sesion';
  static const _kCarrito = 'carrito';
  final SharedPreferences _prefs;
  AlmacenLocal(this._prefs);

  static Future<AlmacenLocal> abrir() async => AlmacenLocal(await SharedPreferences.getInstance());

  Sesion? leerSesion() {
    final t = _prefs.getString(_kSesion);
    return t == null ? null : Sesion.fromJson(jsonDecode(t) as Map<String, dynamic>);
  }

  Future<void> guardarSesion(Sesion? s) async =>
      s == null ? _prefs.remove(_kSesion) : _prefs.setString(_kSesion, jsonEncode(s.toJson()));

  /// Carrito como lista de productos con su cantidad.
  List<(Producto, int)> leerCarrito() {
    final t = _prefs.getString(_kCarrito);
    if (t == null) return [];
    return [
      for (final e in jsonDecode(t) as List)
        (Producto.fromJson(e['producto'] as Map<String, dynamic>), e['cantidad'] as int)
    ];
  }

  Future<void> guardarCarrito(List<(Producto, int)> renglones) => _prefs.setString(
      _kCarrito, jsonEncode([for (final r in renglones) {'producto': r.$1.toJson(), 'cantidad': r.$2}]));
}
