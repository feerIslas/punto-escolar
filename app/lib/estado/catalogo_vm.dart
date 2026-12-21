import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../datos/repositorio.dart';

class CatalogoVM extends ChangeNotifier {
  final RepositorioPE _repo;
  List<Categoria> categorias = [];
  List<Producto> productos = [];
  int? categoriaId;
  String busqueda = '';
  bool cargando = false;
  String? error;
  Timer? _rebote;

  CatalogoVM(this._repo);

  Future<void> cargar() async {
    cargando = true;
    error = null;
    notifyListeners();
    try {
      if (categorias.isEmpty) categorias = await _repo.categorias();
      productos = await _repo.productos(categoriaId: categoriaId, busqueda: busqueda);
    } on ErrorPE catch (e) {
      error = e.mensaje;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  void elegirCategoria(int? id) {
    categoriaId = id;
    cargar();
  }

  /// Búsqueda con "debounce" de 350 ms: no consulta al servidor en cada tecla.
  void buscar(String texto) {
    busqueda = texto;
    _rebote?.cancel();
    _rebote = Timer(const Duration(milliseconds: 350), cargar);
  }

  String nombreCategoria(int id) =>
      categorias.firstWhere((c) => c.id == id, orElse: () => const Categoria(id: 0, nombre: '')).nombre;

  @override
  void dispose() {
    _rebote?.cancel();
    super.dispose();
  }
}
