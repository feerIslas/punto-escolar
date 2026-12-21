// Generado a partir de esquema.sql. Mantener ambos iguales.
const esquemaSql = r'''
-- Esquema de la base de datos de Punto Escolar (SQLite 3)
-- Dinero en centavos (INTEGER) para evitar errores de redondeo.
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS categoria (
  id      INTEGER PRIMARY KEY,
  nombre  TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS producto (
  id               INTEGER PRIMARY KEY,
  sku              TEXT NOT NULL UNIQUE,
  nombre           TEXT NOT NULL,
  categoria_id     INTEGER NOT NULL REFERENCES categoria(id),
  precio_centavos  INTEGER NOT NULL CHECK (precio_centavos > 0),
  existencia       INTEGER NOT NULL DEFAULT 0 CHECK (existencia >= 0),
  activo           INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1))
);

CREATE TABLE IF NOT EXISTS cliente (
  id        INTEGER PRIMARY KEY,
  nombre    TEXT NOT NULL,
  telefono  TEXT NOT NULL UNIQUE CHECK (length(telefono) = 10),
  creado    TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS sesion (
  token       TEXT PRIMARY KEY,
  rol         TEXT NOT NULL CHECK (rol IN ('cliente', 'personal')),
  cliente_id  INTEGER REFERENCES cliente(id),
  creada      TEXT NOT NULL DEFAULT (datetime('now')),
  CHECK ((rol = 'cliente' AND cliente_id IS NOT NULL) OR (rol = 'personal' AND cliente_id IS NULL))
);

CREATE TABLE IF NOT EXISTS pedido (
  id                 INTEGER PRIMARY KEY,
  cliente_id         INTEGER NOT NULL REFERENCES cliente(id),
  estado             TEXT NOT NULL DEFAULT 'recibido'
                     CHECK (estado IN ('recibido','en_preparacion','listo','entregado','cancelado')),
  fecha_recogida     TEXT NOT NULL,
  notas              TEXT NOT NULL DEFAULT '',
  subtotal_centavos  INTEGER NOT NULL,
  iva_centavos       INTEGER NOT NULL,
  total_centavos     INTEGER NOT NULL,
  creado             TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ','now')),
  CHECK (subtotal_centavos + iva_centavos = total_centavos)
);

CREATE TABLE IF NOT EXISTS detalle_pedido (
  pedido_id                 INTEGER NOT NULL REFERENCES pedido(id) ON DELETE CASCADE,
  producto_id               INTEGER NOT NULL REFERENCES producto(id),
  cantidad                  INTEGER NOT NULL CHECK (cantidad BETWEEN 1 AND 50),
  precio_unitario_centavos  INTEGER NOT NULL,
  PRIMARY KEY (pedido_id, producto_id)
);

CREATE TABLE IF NOT EXISTS historial_estado (
  id         INTEGER PRIMARY KEY,
  pedido_id  INTEGER NOT NULL REFERENCES pedido(id) ON DELETE CASCADE,
  estado     TEXT NOT NULL,
  rol        TEXT NOT NULL,
  fecha      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%SZ','now'))
);

CREATE INDEX IF NOT EXISTS ix_producto_categoria ON producto(categoria_id);
CREATE INDEX IF NOT EXISTS ix_pedido_cliente ON pedido(cliente_id);
CREATE INDEX IF NOT EXISTS ix_pedido_estado ON pedido(estado);
''';
