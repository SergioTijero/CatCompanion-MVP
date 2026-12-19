# Cat Companion

MVP de Cat Companion para iOS, versión **1.0.0** (compilación 8). La app está hecha con Flutter y guarda el perfil, los cuidados y los avisos en SQLite local.

- Perfil del gato con nombre, fecha de nacimiento aproximada, raza y foto opcional.
- Historial de peso, vacunas, medicamentos y otros eventos, con edición y filtros.
- Recordatorios con notificaciones locales de iOS y un resumen de la próxima tarea en Inicio.
- Asistente en español mediante Apple Foundation Models en dispositivos compatibles con iOS 26 o posterior. También incluye un modo de orientación básica local.
- Interfaz con etiquetas para VoiceOver y soporte para ampliar el texto al 200 %.

## Ejecutar en iOS

Usa macOS con Xcode y un simulador de iOS, Flutter 3.47.8 y Dart 3.13.7.

```sh
git clone https://github.com/SergioTijero/CatCompanion-MVP.git
cd CatCompanion-MVP
./tool/flutterw pub get
./tool/flutterw devices
./tool/flutterw run -d ID_DEL_SIMULADOR
```

Sustituye `ID_DEL_SIMULADOR` por el identificador que muestra `devices`. El lanzador busca Flutter en `PATH`, `FLUTTER_ROOT` y `~/.local/share/flutter`. Para instalar la app en un iPhone o iPad, abre `ios/Runner.xcworkspace` en Xcode y selecciona tu equipo de desarrollo para la firma.

## Verificar y compilar

```sh
./tool/check.sh
./tool/flutterw build ios --simulator --debug
```

Para ejecutar la prueba de integración del MVP y guardar las capturas en `build/mvp-screenshots`, usa un simulador en ejecución.

```sh
CAT_SCREENSHOT_DIR=build/mvp-screenshots ./tool/flutterw drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/week14_mvp_test.dart \
  -d ID_DEL_SIMULADOR
```
