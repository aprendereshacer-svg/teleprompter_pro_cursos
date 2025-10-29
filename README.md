Teleprompter Pro Cursos - Proyecto Flutter (ready-to-build)
=========================================================

Contenido:
- lib/main.dart       -> Código principal de la aplicación
- pubspec.yaml        -> Dependencias necesarias (camera, path_provider, permission_handler)
- android/.../AndroidManifest.xml -> Permisos Android

Notas importantes:
- Este repositorio contiene un proyecto Flutter mínimo listo para compilar.
- No se incluye la carpeta android/gradle completa (se asume que compilarás desde un proyecto Flutter creado con 'flutter create').

Pasos rápidos para compilar el APK (en tu máquina con Flutter + Android SDK):
1. Instala Flutter: https://flutter.dev/docs/get-started/install
2. Abre una terminal y navega a la carpeta del proyecto.
3. Ejecuta: flutter pub get
4. Conecta tu dispositivo Android o inicia un emulador.
5. Ejecuta: flutter run  (para probar en el dispositivo/emulador)
   o para generar APK: flutter build apk --release
6. El APK generado estará en build/app/outputs/flutter-apk/app-release.apk

Si prefieres, puedo:
- Preparar un ZIP con este proyecto (listo aquí para descargar). ✅
- O darte instrucciones para que te lo compile un desarrollador o un servicio de compilación en la nube.

Limitaciones:
- No puedo compilar el APK aquí (el entorno no tiene Android SDK). Te entrego el proyecto listo para compilar localmente.
