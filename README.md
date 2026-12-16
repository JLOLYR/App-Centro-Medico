# App Centro Médico Ekos (prototipo)

Prototipo funcional en Flutter de la app de pacientes de Centro Médico Ekos (Padre Las Casas): agendamiento, citas, cotizador, informes de exámenes, notificaciones, grupo familiar y ayuda.

Los datos del centro, sus especialidades y profesionales provienen de https://centromedicoekos.cl/. Los precios, las horas disponibles, la paciente, sus citas e informes son **ficticios** (demostración).

## Ejecutar

```bash
flutter pub get
flutter run            # Android / iOS / web
flutter test           # pruebas
flutter build apk      # APK para Android
flutter build web      # versión web (PWA)
```

Requiere Flutter 3.50 o superior (Material se importa desde `package:material_ui`).
