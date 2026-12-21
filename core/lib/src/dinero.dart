/// Cálculos de dinero. Todo se maneja en centavos (enteros) para evitar
/// los errores de redondeo de los números de punto flotante.
library;

/// Tasa general del IVA en México (art. 1 de la Ley del IVA): 16 %.
const int tasaIvaPorcentaje = 16;

/// Desglose de un importe cuyo precio ya incluye IVA, como se exhibe al
/// público en México.
class DesgloseIva {
  final int subtotalCentavos; // base sin IVA
  final int ivaCentavos;
  final int totalCentavos; // lo que paga el cliente

  const DesgloseIva(this.subtotalCentavos, this.ivaCentavos, this.totalCentavos);

  /// Separa el IVA de un total que ya lo incluye.
  /// subtotal = total / 1.16, redondeado al centavo; iva = total - subtotal,
  /// así la suma siempre cuadra exactamente con el total.
  factory DesgloseIva.desdeTotal(int totalCentavos) {
    if (totalCentavos < 0) {
      throw ArgumentError.value(totalCentavos, 'totalCentavos', 'no puede ser negativo');
    }
    final subtotal = (totalCentavos * 100 / (100 + tasaIvaPorcentaje)).round();
    return DesgloseIva(subtotal, totalCentavos - subtotal, totalCentavos);
  }
}

/// Formatea centavos como moneda mexicana: 123456 -> "$1,234.56".
String formatoPesos(int centavos) {
  final negativo = centavos < 0;
  final abs = centavos.abs();
  final pesos = (abs ~/ 100).toString();
  final cent = (abs % 100).toString().padLeft(2, '0');
  final miles = StringBuffer();
  for (var i = 0; i < pesos.length; i++) {
    if (i > 0 && (pesos.length - i) % 3 == 0) miles.write(',');
    miles.write(pesos[i]);
  }
  return '${negativo ? '-' : ''}\$$miles.$cent';
}
