import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar/datos/almacen_local.dart';
import 'package:punto_escolar/datos/repositorio_demo.dart';
import 'package:punto_escolar/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pruebas funcionales de la interfaz con el repositorio en memoria.
void main() {
  late RepositorioDemo repo;

  Future<void> abrirApp(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({});
    final almacen = await AlmacenLocal.abrir();
    repo = RepositorioDemo(pinPersonal: '2468', latencia: Duration.zero);
    await t.binding.setSurfaceSize(const Size(400, 860)); // tamaño de teléfono
    await t.pumpWidget(AppPuntoEscolar(repo: repo, almacen: almacen));
    await t.pumpAndSettle();
  }

  Future<void> registrar(WidgetTester t) async {
    await t.enterText(find.byKey(const Key('campoNombre')), 'Ana López');
    await t.enterText(find.byKey(const Key('campoTelefono')), '7221234567');
    await t.tap(find.byKey(const Key('botonEntrar')));
    await t.pumpAndSettle();
  }

  testWidgets('el formulario valida nombre y teléfono (casos inválidos)', (t) async {
    await abrirApp(t);
    await t.enterText(find.byKey(const Key('campoNombre')), 'A');
    await t.enterText(find.byKey(const Key('campoTelefono')), '12345');
    await t.tap(find.byKey(const Key('botonEntrar')));
    await t.pumpAndSettle();
    expect(find.text('Escribe tu nombre (mínimo 3 letras).'), findsOneWidget);
    expect(find.text('El teléfono debe tener 10 dígitos.'), findsOneWidget);
    expect(find.text('Catálogo'), findsNothing);
  });

  testWidgets('flujo del cliente: catálogo → carrito con IVA → apartado → mis pedidos', (t) async {
    await abrirApp(t);
    await registrar(t);
    expect(find.text('Cuaderno profesional raya 100 hojas'), findsOneWidget);

    await t.tap(find.byKey(const Key('agregar-1')));
    await t.pump();
    await t.tap(find.byTooltip('Agregar uno').first); // 2 cuadernos = $91.00
    await t.pump();

    // Producto agotado: el botón está deshabilitado.
    final lista = find.descendant(of: find.byType(RefreshIndicator), matching: find.byType(Scrollable));
    await t.scrollUntilVisible(find.text('Tijeras escolares punta roma'), 200, scrollable: lista);
    expect(find.text('Agotado'), findsOneWidget);
    final btnTijeras = t.widget<IconButton>(find.byKey(const Key('agregar-10')));
    expect(btnTijeras.onPressed, isNull);

    await t.tap(find.text('Carrito'));
    await t.pumpAndSettle();
    expect(find.text(r'$91.00'), findsWidgets);
    expect(find.text(r'$78.45'), findsOneWidget); // 91 / 1.16
    expect(find.text(r'$12.55'), findsOneWidget); // IVA

    await t.tap(find.byKey(const Key('botonApartar')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('campoNotas')), 'Lista de 3.º');
    await t.tap(find.byKey(const Key('botonConfirmar')));
    await t.pumpAndSettle();
    expect(find.text('PE-000001'), findsOneWidget);

    await t.tap(find.text('Ver mis pedidos'));
    await t.pumpAndSettle();
    expect(find.text('Mis pedidos'), findsWidgets);
    expect(find.text('Recibido'), findsOneWidget);
  });

  testWidgets('búsqueda sin resultados muestra mensaje', (t) async {
    await abrirApp(t);
    await registrar(t);
    await t.enterText(find.byKey(const Key('campoBuscar')), 'calculadora');
    await t.pump(const Duration(milliseconds: 400)); // debounce
    await t.pumpAndSettle();
    expect(find.text('No encontramos productos con ese filtro.'), findsOneWidget);
  });

  testWidgets('personal: PIN incorrecto rechaza; correcto abre panel y avanza estado', (t) async {
    await abrirApp(t);
    // Se crea un pedido de un cliente directamente en el repositorio.
    // runAsync: el repositorio usa Future.delayed, que no avanza dentro del reloj simulado.
    await t.runAsync(() async {
      final cli = await repo.registrarCliente('Ana López', '7221234567');
      var d = DateTime.now().add(const Duration(days: 1));
      if (d.weekday == DateTime.sunday) d = d.add(const Duration(days: 1));
      await repo.crearPedido(cli, {4: 10}, d.toIso8601String().substring(0, 10), '');
    });

    await t.tap(find.text('Soy personal de la papelería'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('campoPin')), '0000');
    await t.tap(find.text('Entrar').last);
    await t.pumpAndSettle();
    expect(find.text('PIN incorrecto.'), findsOneWidget);

    await t.tap(find.text('Soy personal de la papelería'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('campoPin')), '2468');
    await t.tap(find.text('Entrar').last);
    await t.pumpAndSettle();
    expect(find.text('Panel de pedidos'), findsOneWidget);

    await t.tap(find.text('PE-000001'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('avanzar-1')));
    await t.pumpAndSettle();
    expect(find.text('En preparación'), findsWidgets);
  });

  testWidgets('regresión: el filtro del personal no se hereda al cliente y el carrito se vacía al salir', (t) async {
    await abrirApp(t);
    await t.tap(find.text('Soy personal de la papelería'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('campoPin')), '2468');
    await t.tap(find.text('Entrar').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Recibido'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Cerrar sesión'));
    await t.pumpAndSettle();
    await registrar(t);
    await t.tap(find.byKey(const Key('agregar-1')));
    await t.pump();
    await t.tap(find.byTooltip('Cerrar sesión'));
    await t.pumpAndSettle();
    await registrar(t);
    expect(find.byType(Badge).evaluate().map((e) => (e.widget as Badge).isLabelVisible), [false]);
    await t.tap(find.text('Mis pedidos').last);
    await t.pumpAndSettle();
    final app = t.state<State>(find.byType(AppPuntoEscolar));
    expect((app as dynamic).pedidos.filtro, isNull);
  });
}
