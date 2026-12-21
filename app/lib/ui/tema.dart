import 'package:material_ui/material_ui.dart';
import 'package:punto_escolar_core/punto_escolar_core.dart';

/// Identidad visual de Punto Escolar (mismos colores que la app híbrida de la Unidad 2).
const azulPE = Color(0xFF1E3A8A);
const amarilloPE = Color(0xFFFACC15);

ThemeData temaPuntoEscolar() {
  final esquema = ColorScheme.fromSeed(seedColor: azulPE, primary: azulPE, secondary: amarilloPE);
  return ThemeData(
    colorScheme: esquema,
    appBarTheme: const AppBarTheme(backgroundColor: azulPE, foregroundColor: Colors.white),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    ),
  );
}

/// Color de cada estado para que se distinga de un vistazo (y con texto, no
/// solo color, por accesibilidad).
Color colorEstado(EstadoPedido e) => switch (e) {
      EstadoPedido.recibido => const Color(0xFF1D4ED8),
      EstadoPedido.enPreparacion => const Color(0xFFB45309),
      EstadoPedido.listo => const Color(0xFF15803D),
      EstadoPedido.entregado => const Color(0xFF475569),
      EstadoPedido.cancelado => const Color(0xFFB91C1C),
    };

IconData iconoEstado(EstadoPedido e) => switch (e) {
      EstadoPedido.recibido => Icons.inbox_outlined,
      EstadoPedido.enPreparacion => Icons.inventory_2_outlined,
      EstadoPedido.listo => Icons.storefront_outlined,
      EstadoPedido.entregado => Icons.task_alt,
      EstadoPedido.cancelado => Icons.cancel_outlined,
    };

/// Fecha AAAA-MM-DD a texto corto en español: "lun 4 ene 2027".
String fechaCorta(String iso) {
  final d = DateTime.parse(iso);
  const dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
  const meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
  return '${dias[d.weekday - 1]} ${d.day} ${meses[d.month - 1]} ${d.year}';
}
