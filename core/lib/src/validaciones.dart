/// Validaciones de entrada compartidas. Devuelven null si el dato es válido
/// o un mensaje de error en español si no lo es (formato de los validadores
/// de formularios de Flutter).
library;

/// Máximo de piezas de un mismo producto por pedido (regla del negocio para
/// evitar acaparamiento en temporada de regreso a clases).
const int maxPiezasPorProducto = 50;

/// Máximo de días hacia adelante para programar la recogida.
const int maxDiasRecogida = 30;

String? validarNombre(String? v) {
  final t = v?.trim() ?? '';
  if (t.length < 3) return 'Escribe tu nombre (mínimo 3 letras).';
  if (t.length > 80) return 'El nombre es demasiado largo (máximo 80).';
  return null;
}

/// Teléfono mexicano de 10 dígitos (se ignoran espacios y guiones).
String? validarTelefono(String? v) {
  final digitos = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp(r'^\d{10}$').hasMatch(digitos)) return 'El teléfono debe tener 10 dígitos.';
  return null;
}

String normalizarTelefono(String v) => v.replaceAll(RegExp(r'[\s-]'), '');

String? validarCantidad(int cantidad, int existencia) {
  if (cantidad < 1) return 'La cantidad mínima es 1.';
  if (cantidad > maxPiezasPorProducto) return 'Máximo $maxPiezasPorProducto piezas por producto.';
  if (cantidad > existencia) return 'Solo hay $existencia en existencia.';
  return null;
}

/// La recogida debe ser entre hoy y [maxDiasRecogida] días después, y no en
/// domingo (la papelería cierra ese día).
String? validarFechaRecogida(DateTime fecha, DateTime hoy) {
  final f = DateTime(fecha.year, fecha.month, fecha.day);
  final h = DateTime(hoy.year, hoy.month, hoy.day);
  if (f.isBefore(h)) return 'La fecha de recogida no puede ser anterior a hoy.';
  if (f.difference(h).inDays > maxDiasRecogida) {
    return 'Solo se puede apartar con $maxDiasRecogida días de anticipación.';
  }
  if (f.weekday == DateTime.sunday) return 'Los domingos la papelería está cerrada.';
  return null;
}

String fechaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
