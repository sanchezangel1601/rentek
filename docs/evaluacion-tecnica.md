# Evaluación técnica de Rentek

## Alcance y estado

Esta evaluación distingue el código configurado de los servicios y entregables
que ya están operativos. La app móvil utiliza Flutter; el portal conserva su
backend NestJS y PostgreSQL. Firebase es la plataforma prevista para Auth y los
datos móviles.

## Revisión de los diez puntos

1. **Arquitectura de software — implementada.** La app organiza modelos, vistas,
   ViewModels basados en `ChangeNotifier`, servicios y repositorios. Provider
   inyecta dependencias y GoRouter resuelve la navegación.

2. **Almacenamiento y base de datos — parcialmente implementado.** El código
   contempla Cloud Firestore para el catálogo `machines` y solicitudes bajo
   `users/{uid}/rentals`; SharedPreferences conserva caché local. Firebase
   Console muestra la base `default` sin colecciones, y el CLI la identifica
   como Firestore Native Enterprise. El despliegue de reglas devuelve HTTP 403
   al intentar crear `(default)`, incluso al especificar el ID en
   `firebase.json`. No se habilitó facturación. No se migraron datos desde
   PostgreSQL y las rentas móviles no se replican al backend web. No se debe
   presentar el acceso remoto como operativo hasta resolver el despliegue de
   reglas, cargar datos y probar el acceso desde la app.

3. **APIs, networking y protocolos — implementados en código.** La app usa los
   SDK de Firebase para Auth/Firestore y HTTP/HTTPS para Pixabay. El portal usa
   la API REST NestJS y PostgreSQL. La disponibilidad remota de Firestore está
   bloqueada por la configuración descrita en el punto 2.

4. **Theming, UI, DI, rutas, componentes y servicios — implementados.** El tema
   central está en `lib/core/theme.dart`; GoRouter en `lib/core/router.dart`;
   Provider registra las dependencias desde `lib/main.dart`. Las pantallas
   reutilizan widgets y servicios/repositorios.

5. **Seguridad — parcial.** Firebase Authentication con correo/contraseña y
   reglas restrictivas de Firestore están integradas en el código. Las reglas
   de `firestore.rules` aún no están desplegadas, por lo que no protegen una
   base remota. No se ha realizado una auditoría formal contra OWASP MASVS/
   MASTG ni una prueba de penetración. La habilitación del proveedor Email/
   Password debe confirmarse en Firebase Console.

6. **Testing — parcial.** Hay pruebas unitarias y de widgets Flutter en
   `test/rentek_test.dart`, además de pruebas del backend. No se ha ejecutado
   una prueba de integración móvil contra Firebase real y faltan pruebas
   end-to-end de los flujos principales con servicios desplegados.

7. **Permisos — parcial.** Android e iOS declaran permisos de cámara y
   ubicación; la app solicita cámara para check-in y ubicación mientras se usa.
   No obtiene coordenadas ni rastrea maquinaria. El mapa/seguimiento es
   ilustrativo, no GPS operativo.

8. **Versiones — implementadas.** `pubspec.yaml` sigue `MAJOR.MINOR.PATCH+BUILD`.
   El flujo Android de GitHub Actions asigna el número de ejecución como
   `versionCode`; la guía de release documenta builds locales.

9. **Liberaciones firmadas — pendiente (requisito obligatorio).** Hay script y
   workflow para generar APK y AAB firmados, minificados y con checksums, pero
   no existe un keystore local disponible ni se han configurado/verificado los
   secretos de GitHub. No se generó un APK/AAB firmado, por lo que este punto
   todavía no puede marcarse como cumplido. El identificador Android actual
   `com.example.rentek` también debe sustituirse por uno permanente antes de
   publicar en Play Store.

10. **Distribución — configurada, publicación no verificada.** GitHub Releases
    está definido como canal de distribución en Actions. No se confirmó una
    release remota con artefactos. No está configurada distribución por Play
    Console ni Firebase App Distribution.

## Conclusiones

La app tiene una base técnica organizada y los puntos 1, 3, 4 y 8 están
implementados en el código; los puntos 2, 5, 6, 7 y 10 requieren completar o
verificar pasos operativos. **La rúbrica no está completa porque el punto 9 es
obligatorio y todavía no hay una liberación firmada.** Además, el punto 2 está
bloqueado hasta resolver el despliegue de reglas y cargar el catálogo.

Para cerrar los pendientes operativos:

1. Confirmar en Firebase Console el proyecto/edición de la base `default`,
   revisar la pestaña **Seguridad** y resolver el HTTP 403 del CLI. No vincular
   facturación sin revisar costos; luego cargar `machines` y probar
   lectura/escritura con cuentas distintas.
2. Levantar PostgreSQL con la configuración local y decidir/migrar el catálogo
   a Firestore si se requiere que móvil y portal compartan inventario.
3. Crear y respaldar de forma segura una llave de publicación; configurar los
   secretos requeridos en GitHub Actions; cambiar el application ID antes de
   publicar; generar y verificar APK/AAB firmado y publicar el release.
4. Completar pruebas de integración y una revisión OWASP antes de producción.

## Referencias

1. Flutter, *Guide to app architecture*:
   <https://docs.flutter.dev/app-architecture/guide>
2. Flutter, *Testing Flutter apps*:
   <https://docs.flutter.dev/testing/overview>
3. Firebase, *Authenticate with Firebase using password-based accounts*:
   <https://firebase.google.com/docs/auth/flutter/password-auth>
4. Firebase, *Get started with Cloud Firestore*:
   <https://firebase.google.com/docs/firestore/quickstart>
5. Firebase, *Get started with Firebase Security Rules*:
   <https://firebase.google.com/docs/rules/get-started>
6. OWASP, *Mobile Application Security Verification Standard (MASVS)*:
   <https://mas.owasp.org/MASVS/>
7. Android Developers, *Sign your app*:
   <https://developer.android.com/studio/publish/app-signing>
8. GitHub Docs, *About releases*:
   <https://docs.github.com/repositories/releasing-projects-on-github/about-releases>
9. Semantic Versioning, *2.0.0*:
   <https://semver.org/>
