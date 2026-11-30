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

La app móvil está integrada con Firebase Authentication y Cloud Firestore del
proyecto `rentek-7d5aa`; PostgreSQL y NestJS siguen siendo la base/API del
portal web. Firebase Console muestra la base `default`, pero está vacía; el CLI
la identifica como Firestore Native Enterprise. La publicación de reglas sigue
bloqueada: Firebase CLI intenta crear `(default)` y recibe HTTP 403 de
facturación aunque el listado del proyecto muestra esa base. No se habilitó
facturación ni se alteraron datos. Hasta resolver el despliegue de reglas,
cargar el catálogo y probar la app, las operaciones remotas no están listas
para producción.

La app espera una colección `machines`. Cada documento debe incluir `name`,
`brand`, `category`, `specifications` (mapa) y `rates` (lista de mapas con
`period` y `amount`; incluir una tarifa `day`). `operatorFee` es opcional; si
falta, se muestra la tarifa demo de la app. El ID del documento se usa como ID
del equipo. Las reglas permiten lectura pública del catálogo y prohíben que la
app cliente escriba o modifique maquinaria.

Las solicitudes se guardan en `users/{uid}/rentals`; cada usuario solo puede
leer sus propias solicitudes. El check-in actual solo actualiza el estado. Las
fotos y firmas todavía permanecen en el dispositivo y no se suben a Firebase
Storage. La validación de disponibilidad y la confirmación de una renta real
siguen fuera de la app móvil.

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
Los permisos de Internet, cámara y ubicación de Android están declarados en
`android/app/src/main/AndroidManifest.xml`; los permisos de cámara y ubicación
de iOS están descritos en `ios/Runner/Info.plist`. La ubicación se solicita,
pero todavía no se obtiene ni se usa para rastrear maquinaria.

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
| # PDF | Estado actual |
|---|---|
| 1 Arquitectura * | Implementada: **MVVM + Provider** en `models/`, `views/`, `viewmodels/` y `services/`. |
| 2 Almacenamiento | La base Firestore `default` existe, pero está vacía; falta cargar el catálogo y confirmar reglas/acceso. SharedPreferences conserva caché local. Las rentas no se sincronizan con PostgreSQL. |
| 3 APIs / red | Firebase Auth/Firestore y Pixabay integrados en la app; PostgreSQL/NestJS queda para el portal web. El acceso móvil a Firestore aún no se ha verificado. |
| 4 Theming, rutas, componentes | Implementados en `core/theme.dart`, `core/router.dart`, `widgets/` y `MultiProvider` en `main.dart`. |
| 5 Seguridad | Auth y reglas Firestore están implementadas en código; las reglas no están desplegadas. No hay auditoría OWASP formal. |
| 6 Testing | Hay pruebas unitarias/de widgets móviles y pruebas del backend; falta una suite de integración móvil de los flujos completos. |
| 7 Permisos | Cámara y ubicación declaradas/solicitadas. La posición no se obtiene y el GPS de maquinaria es ilustrativo. |
| 8 Versiones | SemVer y build number en `pubspec.yaml`; el workflow usa el número de ejecución de Actions. |
| 9 Liberación * | **Pendiente**: el script y workflow para APK/AAB firmado existen, pero no hay keystore/secretos ni artefactos firmados comprobados. |
| 10 Distribución | GitHub Releases está configurado como canal, pero no se verificó una release publicada. |

**La rúbrica aún no está completa:** los puntos 1 y 9 son obligatorios y el 9
no se cumple hasta generar un APK/AAB firmado. La evaluación detallada,
conclusiones y referencias está en
[`docs/evaluacion-tecnica.md`](docs/evaluacion-tecnica.md).

## 4. Publicación Android

Consulta [`docs/android-release.md`](docs/android-release.md) para crear y
proteger la llave, configurar secretos locales/GitHub, ejecutar el build
firmado, etiquetar una versión aprobada y publicar APK/AAB.

## 5. Firebase Auth y Firestore

La app ya inicializa Firebase y usa Firebase Authentication para registro,
inicio y cierre de sesión con correo y contraseña. Habilita **Email/Password**
en Firebase Console → Authentication → Sign-in method. El acceso con Google y
SMS aún no está habilitado.

La app consulta `machines` y guarda solicitudes en
`users/{uid}/rentals`. Publica las reglas con Firebase CLI después de revisarlas:

```powershell
firebase deploy --only firestore:rules --project rentek-7d5aa
```

Firebase Console muestra una base `default` sin colecciones; `firebase
firestore:databases:list` la identifica como Firestore Native Enterprise. Sin
embargo, `firebase deploy --only firestore:rules` devuelve HTTP 403 al intentar
crear esa base incluso después de especificar `(default)` en `firebase.json`.
Revisa en Firebase Console la base, la pestaña **Seguridad** y la cuenta/proyecto
Firebase seleccionado antes de habilitar facturación o cambiar la edición. No
se habilitó facturación ni se alteraron datos.

Los documentos de catálogo deben cargarse en Firestore antes de que aparezca el
inventario real; si la colección está vacía o inaccesible, la app muestra el
catálogo demo o la última copia local. La base PostgreSQL del backend web no se
migra automáticamente a Firestore. Las solicitudes móviles no crean ni
confirman registros en PostgreSQL.

Para regenerar las opciones de plataforma:

```powershell
flutterfire configure --project=rentek-7d5aa --platforms=android,ios,web
```

## 6. Imágenes Pixabay
La app busca fotos de maquinaria usando el endpoint REST de Pixabay (`https://pixabay.com/api/`).
La página de búsqueda del navegador no es el endpoint de API. Obtén una API key desde tu cuenta de Pixabay y ejecútala sin guardarla en el repositorio:

```powershell
flutter run --dart-define=PIXABAY_API_KEY=TU_API_KEY
```

Los resultados se guardan en caché local por 24 horas. La aplicación muestra el crédito del contribuidor de Pixabay; las fotos pueden seguir cargando con la imagen local de respaldo si no hay clave, conexión o resultados. Para publicar la app, usa un backend propio como proxy y almacena allí las imágenes permitidas: una clave compilada dentro de una app móvil se puede extraer, y Pixabay no permite hotlink permanente de sus imágenes.
