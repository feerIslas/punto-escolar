# Punto Escolar

Aplicación móvil para que los clientes de la papelería **Punto Escolar** aparten su lista escolar desde el teléfono y la recojan sin hacer fila, y para que el personal de mostrador gestione los pedidos.

Proyecto de la Actividad Integradora de *Programación de Aplicaciones Móviles* (UDEMEX, 2026).

- **Demo web (modo demostración, datos en el navegador):** https://feerislas.github.io/punto-escolar/
- **APK firmado para Android:** sección [Releases](https://github.com/feerIslas/punto-escolar/releases)
- PIN del personal en modo demostración: `2468`

## Funciones

| Rol | Funciones |
|---|---|
| Cliente | Registro con nombre y teléfono · catálogo con búsqueda y categorías · carrito con IVA desglosado · apartado con fecha de recogida y notas · seguimiento del estado · cancelación mientras está «Recibido» |
| Personal | Acceso con PIN · panel de todos los pedidos con filtro por estado · avance Recibido → En preparación → Listo para recoger → Entregado · cancelación con devolución al inventario |

## Arquitectura

```
core/       Paquete Dart compartido: modelos, cálculo de IVA en centavos, máquina de estados y validaciones
servidor/   API REST en Dart (shelf) con base de datos SQLite
app/        App Flutter (Android, iOS y web) con patrón MVVM y Repositorio
```

La app depende de la interfaz `RepositorioPE`; hay dos implementaciones: `RepositorioApi` (HTTP contra el servidor) y `RepositorioDemo` (en memoria, para la demo y las pruebas de widgets). Ambas usan las reglas de `core`, igual que el servidor, que además recalcula precios, valida existencias y registra cada cambio de estado en una transacción.

## Requisitos

- Flutter 3.50.3 (Dart 3.14) · Android SDK 36 · JDK 17 o superior
- Para iOS: macOS con Xcode y una cuenta del Apple Developer Program para firmar

## Ejecutar

```bash
# 1) Servidor
cd servidor
dart pub get
PE_PIN_PERSONAL=2468 dart run bin/servidor.dart      # http://localhost:8080

# 2) App contra el servidor (10.0.2.2 es la PC vista desde el emulador de Android)
cd app
flutter run --dart-define=API_URL=http://10.0.2.2:8080

# App en modo demostración (sin servidor)
flutter run
```

## Pruebas

```bash
(cd core && dart test)        # 14 pruebas unitarias
(cd servidor && dart test)    # 8 pruebas de integración HTTP + SQLite
(cd app && flutter test)      # 5 pruebas de widgets
```

GitHub Actions corre las tres suites y compila Android, web e iOS (sin firma) en cada push.

## API

| Método | Ruta | Uso |
|---|---|---|
| GET | `/api/salud` | Verificación de servicio |
| POST | `/api/clientes` | Registro o reingreso del cliente → token |
| POST | `/api/personal/sesion` | Acceso del personal con PIN → token |
| GET | `/api/categorias` | Categorías |
| GET | `/api/productos?categoria=&q=` | Catálogo |
| POST | `/api/pedidos` | Crear pedido (cliente) |
| GET | `/api/pedidos?estado=` | Pedidos propios (cliente) o todos (personal) |
| GET | `/api/pedidos/{id}` | Detalle |
| PATCH | `/api/pedidos/{id}/estado` | Cambio de estado según rol |

Las rutas de pedidos requieren `Authorization: Bearer <token>`. Los errores se devuelven como `{"error": "mensaje"}` con el código HTTP adecuado (400, 401, 404, 409).

## Licencia

MIT
