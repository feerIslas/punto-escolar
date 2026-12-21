/// Núcleo compartido de Punto Escolar.
///
/// La app móvil y el servidor importan este paquete para que las reglas de
/// negocio (IVA, estados del pedido, validaciones) existan en un solo lugar.
library;

export 'src/dinero.dart';
export 'src/estado_pedido.dart';
export 'src/modelos.dart';
export 'src/validaciones.dart';
