import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'datos/almacen_local.dart';
import 'datos/repositorio.dart';
import 'datos/repositorio_api.dart';
import 'datos/repositorio_demo.dart';
import 'estado/alcance.dart';
import 'estado/carrito_vm.dart';
import 'estado/catalogo_vm.dart';
import 'estado/pedidos_vm.dart';
import 'estado/sesion_vm.dart';
import 'ui/pantallas/bienvenida.dart';
import 'ui/pantallas/inicio.dart';
import 'ui/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final almacen = await AlmacenLocal.abrir();
  final RepositorioPE repo =
      Config.modoDemo ? RepositorioDemo(pinPersonal: Config.pinDemo) : RepositorioApi(Config.apiUrl);
  runApp(AppPuntoEscolar(repo: repo, almacen: almacen));
}

class AppPuntoEscolar extends StatefulWidget {
  final RepositorioPE repo;
  final AlmacenLocal almacen;
  const AppPuntoEscolar({super.key, required this.repo, required this.almacen});

  @override
  State<AppPuntoEscolar> createState() => _AppPuntoEscolarState();
}

class _AppPuntoEscolarState extends State<AppPuntoEscolar> {
  late final sesion = SesionVM(widget.repo, widget.almacen);
  late final catalogo = CatalogoVM(widget.repo);
  late final carrito = CarritoVM(widget.repo, widget.almacen);
  late final pedidos = PedidosVM(widget.repo);

  String? _tokenAnterior;

  @override
  void initState() {
    super.initState();
    _tokenAnterior = sesion.sesion?.token;
    sesion.addListener(_alCambiarSesion);
  }

  /// Al cambiar de usuario se limpia el estado del anterior (error detectado
  /// en las pruebas de extremo a extremo: el filtro del personal se heredaba).
  void _alCambiarSesion() {
    final token = sesion.sesion?.token;
    if (token == _tokenAnterior) return;
    _tokenAnterior = token;
    pedidos.reiniciar();
    if (token == null) carrito.vaciar(); // dispositivo compartido: no dejar el carrito del cliente anterior
  }

  @override
  void dispose() {
    sesion.removeListener(_alCambiarSesion);
    for (final vm in [sesion, catalogo, carrito, pedidos]) {
      vm.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Alcance(
        repo: widget.repo,
        sesion: sesion,
        catalogo: catalogo,
        carrito: carrito,
        pedidos: pedidos,
        child: MaterialApp(
          title: 'Punto Escolar',
          debugShowCheckedModeBanner: false,
          theme: temaPuntoEscolar(),
          // Navegación según el rol: sin sesión -> bienvenida; cliente -> tienda; personal -> panel.
          home: ListenableBuilder(
            listenable: sesion,
            builder: (_, _) {
              final s = sesion.sesion;
              if (s == null) return const PantallaBienvenida();
              return s.esPersonal ? const PantallaPanelPersonal() : const PantallaInicioCliente();
            },
          ),
        ),
      );
}
