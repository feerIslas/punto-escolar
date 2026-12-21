/// Catálogo de ejemplo de la papelería (precios con IVA incluido, en centavos).
/// Los precios son ilustrativos, no una lista de precios real.
const categoriasIniciales = ['Cuadernos', 'Escritura', 'Arte y manualidades', 'Geometría', 'Papel'];

const productosIniciales = <(String, String, int, int, int)>[
  // (sku, nombre, categoría 1-5, precio en centavos, existencia)
  ('CUA-PR100', 'Cuaderno profesional raya 100 hojas', 1, 4550, 120),
  ('CUA-PC100', 'Cuaderno profesional cuadro chico 100 hojas', 1, 4550, 95),
  ('CUA-IT100', 'Cuaderno italiano doble raya 100 hojas', 1, 3290, 60),
  ('ESC-LAP2', 'Lápiz grafito No. 2 (pieza)', 2, 650, 400),
  ('ESC-BOLA4', 'Bolígrafo punto mediano, 4 colores', 2, 4800, 80),
  ('ESC-GOMA', 'Goma blanca para lápiz', 2, 700, 250),
  ('ESC-SAC', 'Sacapuntas metálico', 2, 900, 150),
  ('ART-COL12', 'Colores de madera, caja con 12', 3, 6900, 70),
  ('ART-PEG40', 'Lápiz adhesivo 40 g', 3, 3500, 90),
  ('ART-TIJ', 'Tijeras escolares punta roma', 3, 2900, 0),
  ('GEO-JGO', 'Juego de geometría 4 piezas', 4, 5200, 45),
  ('GEO-COMP', 'Compás de precisión', 4, 7500, 30),
  ('PAP-BOND100', 'Hojas blancas tamaño carta, paquete con 100', 5, 5900, 55),
  ('PAP-IRIS50', 'Papel iris, paquete con 50', 5, 4200, 40),
];
