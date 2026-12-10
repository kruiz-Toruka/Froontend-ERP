# toruka_erp

A new Flutter project.

Al iniciar, la aplicación muestra una animación con el logo de Toruka mientras
restaura la sesión. La animación dura al menos 3,2 segundos y permanece visible
si la restauración tarda más; después abre el dashboard o el inicio de sesión.
El logo se reutiliza en el acceso y el dashboard; los iconos de Android y
Windows se encuentran en `android/app/src/main/res` y
`windows/runner/resources/app_icon.ico`, respectivamente.

## Google Maps

En Google Cloud, activa la facturación y las siguientes APIs para Windows:
**Maps JavaScript API**, **Places API (New)** y **Geocoding API**. La búsqueda
usa Places API (New), no Places API (Legacy).

Proporciona una clave de Windows mediante `--dart-define`, por ejemplo, usando
una variable de entorno local:

```powershell
flutter run -d windows --dart-define="GOOGLE_MAPS_API_KEY=$env:GOOGLE_MAPS_API_KEY"
```

La clave queda incluida en la aplicación distribuida: no es un secreto.
Usa claves separadas para Windows y Android, restringe las APIs permitidas y
configura alertas de consumo. En Windows, el mapa se carga desde contenido
local de WebView2; verifica qué restricciones de aplicación acepta Google
para ese origen antes de desplegar. No supongas que una restricción de sitio
web funcionará ni uses una clave sin restricciones como solución de producción.

Para Android, activa **Maps SDK for Android** y configura su clave mediante
`GOOGLE_MAPS_API_KEY` en `android/local.properties`, una propiedad de Gradle o
una variable de entorno. Restringe esa clave a la aplicación Android y sus APIs
necesarias. No guardes claves reales en archivos versionados.

En el detalle de un expediente, los cambios del inmueble se reciben mediante
SignalR y el detalle se vuelve a consultar. Si no existen coordenadas y hay
una dirección, el mapa puede sugerir una ubicación aproximada; el usuario debe
revisarla y confirmarla antes de guardarla. Una ubicación ya guardada no se
sustituye por una sugerencia. La dirección se envía al servicio de
geocodificación de Google en Windows o al geocodificador del dispositivo en
Android. La designación catastral mostrada no localiza por sí sola la parcela.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
