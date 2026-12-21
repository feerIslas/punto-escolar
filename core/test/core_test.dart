import 'package:punto_escolar_core/punto_escolar_core.dart';
import 'package:test/test.dart';

void main() {
  group('DesgloseIva', () {
    test('caso normal: \$116.00 se separa en 100 + 16', () {
      final d = DesgloseIva.desdeTotal(11600);
      expect(d.subtotalCentavos, 10000);
      expect(d.ivaCentavos, 1600);
    });
    test('redondeo: la suma siempre cuadra con el total', () {
      for (final t in [1, 7, 99, 1234, 4550, 99999]) {
        final d = DesgloseIva.desdeTotal(t);
        expect(d.subtotalCentavos + d.ivaCentavos, t);
      }
    });
    test('límite: total cero', () {
      final d = DesgloseIva.desdeTotal(0);
      expect([d.subtotalCentavos, d.ivaCentavos], [0, 0]);
    });
    test('inválido: total negativo lanza error', () {
      expect(() => DesgloseIva.desdeTotal(-1), throwsArgumentError);
    });
  });

  test('formatoPesos', () {
    expect(formatoPesos(0), r'$0.00');
    expect(formatoPesos(5), r'$0.05');
    expect(formatoPesos(123456), r'$1,234.56');
    expect(formatoPesos(100000000), r'$1,000,000.00');
  });

  group('Máquina de estados', () {
    test('flujo normal del personal', () {
      expect(transicionPermitida(EstadoPedido.recibido, EstadoPedido.enPreparacion, esPersonal: true), isTrue);
      expect(transicionPermitida(EstadoPedido.listo, EstadoPedido.entregado, esPersonal: true), isTrue);
    });
    test('no se puede saltar estados ni salir de un estado final', () {
      expect(transicionPermitida(EstadoPedido.recibido, EstadoPedido.entregado, esPersonal: true), isFalse);
      expect(transicionPermitida(EstadoPedido.entregado, EstadoPedido.cancelado, esPersonal: true), isFalse);
      expect(transicionPermitida(EstadoPedido.cancelado, EstadoPedido.recibido, esPersonal: true), isFalse);
    });
    test('el cliente solo cancela mientras está recibido', () {
      expect(transicionPermitida(EstadoPedido.recibido, EstadoPedido.cancelado, esPersonal: false), isTrue);
      expect(transicionPermitida(EstadoPedido.enPreparacion, EstadoPedido.cancelado, esPersonal: false), isFalse);
      expect(transicionPermitida(EstadoPedido.recibido, EstadoPedido.enPreparacion, esPersonal: false), isFalse);
    });
    test('claves de BD ida y vuelta', () {
      for (final e in EstadoPedido.values) {
        expect(EstadoPedido.desdeClave(e.clave), e);
      }
      expect(() => EstadoPedido.desdeClave('perdido'), throwsFormatException);
    });
  });

  group('Validaciones', () {
    test('teléfono', () {
      expect(validarTelefono('722 123 4567'), isNull);
      expect(validarTelefono('722-123-456'), isNotNull); // 9 dígitos
      expect(validarTelefono('72212345678'), isNotNull); // 11 dígitos
      expect(validarTelefono('abc1234567'), isNotNull);
    });
    test('nombre', () {
      expect(validarNombre('Ana'), isNull);
      expect(validarNombre('  A '), isNotNull);
      expect(validarNombre('x' * 81), isNotNull);
    });
    test('cantidad: normal, límites e inválidos', () {
      expect(validarCantidad(3, 10), isNull);
      expect(validarCantidad(1, 1), isNull);
      expect(validarCantidad(50, 100), isNull);
      expect(validarCantidad(0, 10), isNotNull);
      expect(validarCantidad(51, 100), isNotNull);
      expect(validarCantidad(11, 10), isNotNull);
    });
    test('fecha de recogida', () {
      final lunes = DateTime(2027, 1, 4);
      expect(validarFechaRecogida(lunes, lunes), isNull); // hoy
      expect(validarFechaRecogida(DateTime(2027, 1, 3), lunes), isNotNull); // ayer (domingo)
      expect(validarFechaRecogida(DateTime(2027, 2, 3), lunes), isNull); // +30 días
      expect(validarFechaRecogida(DateTime(2027, 2, 4), lunes), isNotNull); // +31 días
      expect(validarFechaRecogida(DateTime(2027, 1, 10), lunes), isNotNull); // domingo
    });
  });

  test('folio', () {
    expect(Pedido.folioDesdeId(7), 'PE-000007');
  });
}
