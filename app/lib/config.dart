/// Configuración por ambiente, inyectada al compilar con --dart-define.
///
///   flutter run --dart-define=API_URL=http://10.0.2.2:8080
///
/// Si API_URL queda vacío, la app trabaja en "modo demostración" con datos en
/// memoria, útil para revisar la interfaz sin levantar el servidor.
class Config {
  static const apiUrl = String.fromEnvironment('API_URL');
  static bool get modoDemo => apiUrl.isEmpty;
  static const pinDemo = '2468';
}
