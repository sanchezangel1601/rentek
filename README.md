# Rentek – Plataforma de renta de maquinaria

Rentek conserva su aplicación móvil Flutter y agrega una plataforma web/API:

- `backend/`: REST con NestJS, PostgreSQL y `pgvector`.
- `frontend/`: portal SvelteKit para catálogo, cotizaciones y asesoría.
- `infra/`: Docker Compose para PostgreSQL y n8n.
- La app Flutter sigue en la raíz y puede funcionar independientemente del portal.

## Plataforma web y API

Requiere Node.js, npm y Docker Desktop con el motor iniciado.

```powershell
Copy-Item .env.example .env
Copy-Item frontend/.env.example frontend/.env
# Cambia INTERNAL_API_KEY por un secreto aleatorio antes de iniciar los servicios.
docker compose -f infra/docker-compose.yml up -d
npm install
npm run db:migrate
npm run db:seed
npm run dev:api
```

En otra terminal, inicia el portal:

```powershell
npm run dev:web
```

El API estará en `http://localhost:3000/api` y la web en `http://localhost:5173`.
PostgreSQL escucha solo en localhost. Las migraciones crean las tablas B2B,
maquinaria/tarifas, reservas con restricción de traslapes, cotizaciones,
logística y vectores de 1536 dimensiones. Los datos demo son ficticios.

La app Flutter consulta `GET /api/machines` cuando se configura
`RENTEK_API_BASE_URL`; guarda el último catálogo para uso sin conexión y muestra
los datos demo locales si no se configura el API o aún no hay caché disponible.
Para usar un teléfono físico, inicia el backend en la computadora y ejecuta
Flutter con la IP local de esa computadora (no `localhost`):

```powershell
flutter run --dart-define=RENTEK_API_BASE_URL=http://192.168.1.25:3000/api
```

Reemplaza `192.168.1.25` por la IP de la computadora y permite el acceso al
puerto 3000 en la red local. Para una versión de producción, usa una URL HTTPS.

### Integraciones externas

- Google Routes requiere `GOOGLE_MAPS_API_KEY`. Sin clave, la cotización se
  marca como estimación de distancia en línea recta, no como una ruta real.
- Asesoría RAG requiere `OPENAI_API_KEY`; el portal llama al webhook n8n y n8n
  reenvía la solicitud al endpoint interno autenticado de NestJS.
- Para preparar documentos, envía fragmentos de texto al endpoint
  `POST /api/internal/knowledge/ingest` con `x-internal-api-key` y los campos
  `source`, `title` y `content`. El backend genera y guarda el embedding.
- Importa `infra/n8n/workflows/technical-advisor.json` desde el editor n8n.
  Crea una credencial **Header Auth** llamada `Rentek internal API key` con el
  nombre de header `x-internal-api-key` y el mismo valor aleatorio configurado
  en `INTERNAL_API_KEY`; después selecciónala en el nodo del workflow y actívalo.
- La API de negocio mantiene en NestJS las reglas de disponibilidad y precio;
  n8n/IA no confirma ni altera reservas.

Las llaves de Maps, OpenAI y la API interna no se guardan en el repositorio.
No expongas n8n ni este API a internet sin autenticación de usuarios, límites
de uso, HTTPS y revisión de seguridad.

App móvil migrada desde los diseños de Stitch (7 pantallas + `DESIGN.md`).

## 1. Correr el proyecto
```bash
flutter create . --org com.rentek --project-name rentek   # genera android/ e ios/
flutter pub get
flutter run
flutter test
```
**Permisos** (obligatorio, añádelos tras `flutter create`):

`android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```
`ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key><string>Para el acta fotográfica de entrega</string>
<key>NSLocationWhenInUseUsageDescription</key><string>Para el seguimiento GPS de tu renta</string>
```

## 2. Pantallas (Stitch → Flutter)
| Stitch | Archivo |
|---|---|
| inicio_de_sesi_n | `views/login_view.dart` |
| registro_de_usuario | `views/register_view.dart` |
| modo_guiado_y_asesor_ia | `views/guided_view.dart` |
| modo_experto_y_cat_logo | `views/catalog_view.dart` |
| confirmar_pre_reserva | `views/booking_view.dart` |
| mis_rentas_rastreo_gps_en_vivo | `views/rentals_view.dart` |
| check_in_con_c_mara_acta_de_entrega | `views/checkin_view.dart` |
| DESIGN.md | `core/theme.dart` |

## 3. Mapa contra los puntos del PDF
| # PDF | Dónde está |
|---|---|
| 1 Arquitectura * | **MVVM + Provider**: `models/`, `views/`, `viewmodels/` (ChangeNotifier), `services/` |
| 2 Almacenamiento | `services/storage_service.dart` (SharedPreferences): sesión, usuarios, rentas y caché de imágenes |
| 3 APIs / red | Búsqueda de imágenes Pixabay con caché de 24 h; la API de inventario de maquinaria sigue pendiente |
| 4 Theming, rutas, componentes | `core/theme.dart`, `core/router.dart` (go_router), `widgets/common.dart`, inyección con `MultiProvider` en `main.dart` |
| 5 Seguridad | Hash SHA-256 de contraseña, validación de entradas (`core/validators.dart`), bloqueo tras 5 intentos fallidos, rutas protegidas con `redirect`, imágenes a calidad 70 sin guardar en galería |
| 6 Testing | `test/rentek_test.dart`: 4 pruebas unitarias + 1 de widget |
| 7 Permisos | `services/permission_service.dart`: cámara (check-in) y ubicación (rentas) |
| 8 Versiones | `version: MAJOR.MINOR.PATCH+BUILD` en `pubspec.yaml`; GitHub Actions usa un build number incremental |
| 9 Liberación * | APK/AAB firmado y minificado con los secretos de firma fuera del código |
| 10 Distribución | GitHub Releases con APK, AAB, notas y checksums |

Elige para el documento: los obligatorios (1 y 9) + 3 más. Los más completos aquí: **4, 5 y 7** (o 2 y 6).

## 4. Publicación Android

Consulta [`docs/android-release.md`](docs/android-release.md) para crear y
proteger la llave, configurar secretos locales/GitHub, ejecutar el build
firmado, etiquetar una versión aprobada y publicar APK/AAB.

## 5. Firebase Auth y API (para subir de nivel)
```bash
flutter pub add firebase_core firebase_auth
dart pub global activate flutterfire_cli && flutterfire configure
```
```dart
class FirebaseAuthService implements AuthService {
  final _a = FirebaseAuth.instance;
  @override String? get currentUser => _a.currentUser?.email;
  @override String? get currentName => _a.currentUser?.displayName;
  @override Future<void> login(String e, String p) async {
    try { await _a.signInWithEmailAndPassword(email: e.trim(), password: p); }
    on FirebaseAuthException { throw AuthException('Correo o contraseña incorrectos'); }
  }
  @override Future<void> register(String n, String e, String p) async {
    final c = await _a.createUserWithEmailAndPassword(email: e.trim(), password: p);
    await c.user?.updateDisplayName(n);
  }
  @override Future<void> logout() => _a.signOut();
}
```
En `main.dart`: `await Firebase.initializeApp(...)` y cambia `MockAuthService(storage)` por `FirebaseAuthService()`.
Nota: `currentUser` debe seguir siendo síncrono, y `AuthVM` ya notifica al router al cambiar la sesión.

La app usa el API anterior para el catálogo; las reservas móviles siguen siendo
pre-reservas locales y no crean órdenes en el backend.

## 6. Imágenes Pixabay
La app busca fotos de maquinaria usando el endpoint REST de Pixabay (`https://pixabay.com/api/`).
La página de búsqueda del navegador no es el endpoint de API. Obtén una API key desde tu cuenta de Pixabay y ejecútala sin guardarla en el repositorio:

```powershell
flutter run --dart-define=PIXABAY_API_KEY=TU_API_KEY
```

Los resultados se guardan en caché local por 24 horas. La aplicación muestra el crédito del contribuidor de Pixabay; las fotos pueden seguir cargando con la imagen local de respaldo si no hay clave, conexión o resultados. Para publicar la app, usa un backend propio como proxy y almacena allí las imágenes permitidas: una clave compilada dentro de una app móvil se puede extraer, y Pixabay no permite hotlink permanente de sus imágenes.
