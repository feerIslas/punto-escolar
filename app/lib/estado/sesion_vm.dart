import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

import '../datos/almacen_local.dart';
import '../datos/repositorio.dart';

/// Estado de la sesión (MVVM: la vista observa este ChangeNotifier).
class SesionVM extends ChangeNotifier {
  final RepositorioPE _repo;
  final AlmacenLocal _almacen;
  Sesion? sesion;
  bool cargando = false;
  String? error;

  SesionVM(this._repo, this._almacen) : sesion = _almacen.leerSesion();

  Future<bool> _ejecutar(Future<Sesion> Function() accion) async {
    cargando = true;
    error = null;
    notifyListeners();
    try {
      sesion = await accion();
      await _almacen.guardarSesion(sesion);
      return true;
    } on ErrorPE catch (e) {
      error = e.mensaje;
      return false;
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  Future<bool> registrar(String nombre, String telefono) =>
      _ejecutar(() => _repo.registrarCliente(nombre, telefono));

  Future<bool> entrarPersonal(String pin) => _ejecutar(() => _repo.iniciarPersonal(pin));

  Future<void> salir() async {
    sesion = null;
    await _almacen.guardarSesion(null);
    notifyListeners();
  }
}
