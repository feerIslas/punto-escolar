import 'dart:math';

import 'package:punto_escolar_core/punto_escolar_core.dart';
import 'package:sqlite3/sqlite3.dart';

import 'datos_iniciales.dart';

/// Error de negocio con su código HTTP sugerido.
class ErrorApi implements Exception {
  final int estadoHttp;
  final String mensaje;
  ErrorApi(this.estadoHttp, this.mensaje);
  @override
  String toString() => 'ErrorApi($estadoHttp): $mensaje';
}

/// Acceso a datos sobre SQLite. Todas las consultas usan parámetros (?)
/// para evitar inyección de SQL.
class Repositorio {
  final Database db;
  final String pinPersonal;
  final Random _rnd = Random.secure();

  Repositorio(this.db, {required this.pinPersonal});

  /// Abre (o crea) la base de datos y aplica el esquema.
  factory Repositorio.abrir(String ruta, String esquemaSql, {required String pinPersonal}) {
    final db = ruta == ':memory:' ? sqlite3.openInMemory() : sqlite3.open(ruta);
    db.execute(esquemaSql);
    final repo = Repositorio(db, pinPersonal: pinPersonal);
    repo._sembrarSiVacia();
    return repo;
  }

  void _sembrarSiVacia() {
    final n = db.select('SELECT COUNT(*) AS n FROM categoria').first['n'] as int;
    if (n > 0) return;
    final insCat = db.prepare('INSERT INTO categoria (id, nombre) VALUES (?, ?)');
    for (var i = 0; i < categoriasIniciales.length; i++) {
      insCat.execute([i + 1, categoriasIniciales[i]]);
    }
    insCat.dispose();
    final insProd = db.prepare(
        'INSERT INTO producto (sku, nombre, categoria_id, precio_centavos, existencia) VALUES (?, ?, ?, ?, ?)');
    for (final p in productosIniciales) {
      insProd.execute([p.$1, p.$2, p.$3, p.$4, p.$5]);
    }
    insProd.dispose();
  }

  // ---------- Sesiones ----------
  String _nuevoToken() =>
      List.generate(32, (_) => _rnd.nextInt(256).toRadixString(16).padLeft(2, '0')).join();

  Sesion registrarCliente(String nombre, String telefono) {
    final errNombre = validarNombre(nombre);
    final errTel = validarTelefono(telefono);
    if (errNombre != null) throw ErrorApi(400, errNombre);
    if (errTel != null) throw ErrorApi(400, errTel);
    final tel = normalizarTelefono(telefono);
    // Si el teléfono ya existe se reutiliza el cliente (inicio de sesión simple).
    db.execute('INSERT INTO cliente (nombre, telefono) VALUES (?, ?) '
        'ON CONFLICT(telefono) DO UPDATE SET nombre = excluded.nombre', [nombre.trim(), tel]);
    final id = db.select('SELECT id FROM cliente WHERE telefono = ?', [tel]).first['id'] as int;
    final token = _nuevoToken();
    db.execute("INSERT INTO sesion (token, rol, cliente_id) VALUES (?, 'cliente', ?)", [token, id]);
    return Sesion(token: token, rol: 'cliente', clienteId: id, nombre: nombre.trim());
  }

  Sesion iniciarPersonal(String pin) {
    if (pin != pinPersonal) throw ErrorApi(401, 'PIN incorrecto.');
    final token = _nuevoToken();
    db.execute("INSERT INTO sesion (token, rol) VALUES (?, 'personal')", [token]);
    return Sesion(token: token, rol: 'personal', nombre: 'Personal de mostrador');
  }

  Sesion? sesionPorToken(String token) {
    final r = db.select(
        'SELECT s.token, s.rol, s.cliente_id, c.nombre FROM sesion s '
        'LEFT JOIN cliente c ON c.id = s.cliente_id WHERE s.token = ?',
        [token]);
    if (r.isEmpty) return null;
    final f = r.first;
    return Sesion(
      token: f['token'] as String,
      rol: f['rol'] as String,
      clienteId: f['cliente_id'] as int?,
      nombre: (f['nombre'] as String?) ?? 'Personal de mostrador',
    );
  }

  // ---------- Catálogo ----------
  List<Categoria> categorias() => db
      .select('SELECT id, nombre FROM categoria ORDER BY id')
      .map((f) => Categoria(id: f['id'] as int, nombre: f['nombre'] as String))
      .toList();

  List<Producto> productos({int? categoriaId, String? busqueda}) {
    final where = <String>['activo = 1'];
    final params = <Object?>[];
    if (categoriaId != null) {
      where.add('categoria_id = ?');
      params.add(categoriaId);
    }
    if (busqueda != null && busqueda.trim().isNotEmpty) {
      where.add('nombre LIKE ?');
      params.add('%${busqueda.trim()}%');
    }
    return db
        .select(
            'SELECT id, sku, nombre, categoria_id, precio_centavos, existencia FROM producto '
            'WHERE ${where.join(' AND ')} ORDER BY categoria_id, nombre',
            params)
        .map(_filaProducto)
        .toList();
  }

  Producto _filaProducto(Row f) => Producto(
        id: f['id'] as int,
        sku: f['sku'] as String,
        nombre: f['nombre'] as String,
        categoriaId: f['categoria_id'] as int,
        precioCentavos: f['precio_centavos'] as int,
        existencia: f['existencia'] as int,
      );

  // ---------- Pedidos ----------
  /// Crea un pedido en una sola transacción: valida existencias, congela
  /// precios del servidor (no confía en los del cliente), descuenta inventario
  /// y registra el historial. Si algo falla, se revierte todo.
  Pedido crearPedido(Sesion s, List<({int productoId, int cantidad})> renglones,
      String fechaRecogida, String notas, {DateTime? hoy}) {
    if (s.esPersonal) throw ErrorApi(403, 'Solo los clientes pueden crear pedidos.');
    if (renglones.isEmpty) throw ErrorApi(400, 'El pedido no tiene productos.');
    final ids = renglones.map((r) => r.productoId).toSet();
    if (ids.length != renglones.length) throw ErrorApi(400, 'Hay productos repetidos en el pedido.');
    final fecha = DateTime.tryParse(fechaRecogida);
    if (fecha == null) throw ErrorApi(400, 'Fecha de recogida inválida.');
    final errFecha = validarFechaRecogida(fecha, hoy ?? DateTime.now());
    if (errFecha != null) throw ErrorApi(400, errFecha);
    if (notas.length > 300) throw ErrorApi(400, 'Las notas admiten máximo 300 caracteres.');

    db.execute('BEGIN IMMEDIATE');
    try {
      var total = 0;
      final precios = <int, int>{};
      for (final r in renglones) {
        final q = db.select(
            'SELECT nombre, precio_centavos, existencia FROM producto WHERE id = ? AND activo = 1',
            [r.productoId]);
        if (q.isEmpty) throw ErrorApi(404, 'El producto ${r.productoId} no existe.');
        final f = q.first;
        final err = validarCantidad(r.cantidad, f['existencia'] as int);
        if (err != null) throw ErrorApi(409, '${f['nombre']}: $err');
        precios[r.productoId] = f['precio_centavos'] as int;
        total += r.cantidad * (f['precio_centavos'] as int);
      }
      final d = DesgloseIva.desdeTotal(total);
      db.execute(
          'INSERT INTO pedido (cliente_id, fecha_recogida, notas, subtotal_centavos, iva_centavos, total_centavos) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [s.clienteId, fechaIso(fecha), notas.trim(), d.subtotalCentavos, d.ivaCentavos, d.totalCentavos]);
      final pedidoId = db.lastInsertRowId;
      for (final r in renglones) {
        db.execute(
            'INSERT INTO detalle_pedido (pedido_id, producto_id, cantidad, precio_unitario_centavos) VALUES (?, ?, ?, ?)',
            [pedidoId, r.productoId, r.cantidad, precios[r.productoId]]);
        db.execute('UPDATE producto SET existencia = existencia - ? WHERE id = ?', [r.cantidad, r.productoId]);
      }
      db.execute("INSERT INTO historial_estado (pedido_id, estado, rol) VALUES (?, 'recibido', 'cliente')", [pedidoId]);
      db.execute('COMMIT');
      return pedido(s, pedidoId);
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  List<Pedido> pedidos(Sesion s, {EstadoPedido? estado}) {
    final where = <String>[];
    final params = <Object?>[];
    if (!s.esPersonal) {
      where.add('p.cliente_id = ?');
      params.add(s.clienteId);
    }
    if (estado != null) {
      where.add('p.estado = ?');
      params.add(estado.clave);
    }
    final ids = db
        .select(
            'SELECT p.id FROM pedido p ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
            'ORDER BY p.id DESC',
            params)
        .map((f) => f['id'] as int);
    return [for (final id in ids) pedido(s, id)];
  }

  Pedido pedido(Sesion s, int id) {
    final q = db.select(
        'SELECT p.*, c.nombre AS cliente_nombre FROM pedido p JOIN cliente c ON c.id = p.cliente_id WHERE p.id = ?',
        [id]);
    // Un cliente no puede ver pedidos ajenos: se responde 404 para no revelar que existen.
    if (q.isEmpty || (!s.esPersonal && q.first['cliente_id'] != s.clienteId)) {
      throw ErrorApi(404, 'Pedido no encontrado.');
    }
    final f = q.first;
    final partidas = db
        .select(
            'SELECT d.producto_id, pr.nombre, d.cantidad, d.precio_unitario_centavos FROM detalle_pedido d '
            'JOIN producto pr ON pr.id = d.producto_id WHERE d.pedido_id = ? ORDER BY pr.nombre',
            [id])
        .map((r) => Partida(
              productoId: r['producto_id'] as int,
              nombre: r['nombre'] as String,
              cantidad: r['cantidad'] as int,
              precioUnitarioCentavos: r['precio_unitario_centavos'] as int,
            ))
        .toList();
    return Pedido(
      id: id,
      folio: Pedido.folioDesdeId(id),
      clienteId: f['cliente_id'] as int,
      clienteNombre: f['cliente_nombre'] as String,
      estado: EstadoPedido.desdeClave(f['estado'] as String),
      creado: DateTime.parse(f['creado'] as String),
      fechaRecogida: f['fecha_recogida'] as String,
      notas: f['notas'] as String,
      partidas: partidas,
      totales: DesgloseIva(
          f['subtotal_centavos'] as int, f['iva_centavos'] as int, f['total_centavos'] as int),
    );
  }

  /// Cambia el estado validando la máquina de estados y el rol. Si se cancela,
  /// regresa las piezas al inventario dentro de la misma transacción.
  Pedido cambiarEstado(Sesion s, int id, EstadoPedido nuevo) {
    final actual = pedido(s, id); // valida existencia y propiedad
    if (!transicionPermitida(actual.estado, nuevo, esPersonal: s.esPersonal)) {
      throw ErrorApi(409, 'No se puede pasar de "${actual.estado.etiqueta}" a "${nuevo.etiqueta}".');
    }
    db.execute('BEGIN IMMEDIATE');
    try {
      db.execute('UPDATE pedido SET estado = ? WHERE id = ?', [nuevo.clave, id]);
      if (nuevo == EstadoPedido.cancelado) {
        for (final p in actual.partidas) {
          db.execute('UPDATE producto SET existencia = existencia + ? WHERE id = ?', [p.cantidad, p.productoId]);
        }
      }
      db.execute('INSERT INTO historial_estado (pedido_id, estado, rol) VALUES (?, ?, ?)', [id, nuevo.clave, s.rol]);
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
    return pedido(s, id);
  }
}
