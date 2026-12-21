/// Ciclo de vida de un pedido y transiciones permitidas.
library;

enum EstadoPedido {
  recibido('Recibido'),
  enPreparacion('En preparación'),
  listo('Listo para recoger'),
  entregado('Entregado'),
  cancelado('Cancelado');

  final String etiqueta;
  const EstadoPedido(this.etiqueta);

  /// Nombre que se guarda en la base de datos y viaja en el JSON.
  String get clave => switch (this) {
        EstadoPedido.recibido => 'recibido',
        EstadoPedido.enPreparacion => 'en_preparacion',
        EstadoPedido.listo => 'listo',
        EstadoPedido.entregado => 'entregado',
        EstadoPedido.cancelado => 'cancelado',
      };

  static EstadoPedido desdeClave(String clave) => EstadoPedido.values.firstWhere(
        (e) => e.clave == clave,
        orElse: () => throw FormatException('Estado desconocido: $clave'),
      );

  bool get esFinal => this == EstadoPedido.entregado || this == EstadoPedido.cancelado;
}

/// Máquina de estados del pedido:
/// recibido -> en_preparacion -> listo -> entregado
/// recibido | en_preparacion | listo -> cancelado
const Map<EstadoPedido, Set<EstadoPedido>> _transiciones = {
  EstadoPedido.recibido: {EstadoPedido.enPreparacion, EstadoPedido.cancelado},
  EstadoPedido.enPreparacion: {EstadoPedido.listo, EstadoPedido.cancelado},
  EstadoPedido.listo: {EstadoPedido.entregado, EstadoPedido.cancelado},
  EstadoPedido.entregado: {},
  EstadoPedido.cancelado: {},
};

/// Indica si el rol puede mover el pedido de [desde] a [hacia].
/// El cliente solo puede cancelar mientras el pedido sigue en "recibido";
/// el personal puede hacer cualquier transición válida.
bool transicionPermitida(EstadoPedido desde, EstadoPedido hacia, {required bool esPersonal}) {
  if (!(_transiciones[desde]?.contains(hacia) ?? false)) return false;
  if (esPersonal) return true;
  return desde == EstadoPedido.recibido && hacia == EstadoPedido.cancelado;
}

/// Siguiente estado "normal" (para el botón principal del panel del personal).
EstadoPedido? siguienteEstado(EstadoPedido e) => switch (e) {
      EstadoPedido.recibido => EstadoPedido.enPreparacion,
      EstadoPedido.enPreparacion => EstadoPedido.listo,
      EstadoPedido.listo => EstadoPedido.entregado,
      _ => null,
    };
