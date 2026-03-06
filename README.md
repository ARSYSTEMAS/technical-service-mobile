# Servicio Técnico Daka - Mobile App

Aplicación móvil Flutter para la gestión de servicios técnicos.

## Requisitos

- Flutter SDK >= 3.3.4
- Android Studio (con JDK incluido)
- Dispositivo Android o emulador

## Instalación

```bash
git clone <url-del-repositorio>
flutter pub get
```

## Flavors (Entornos)

La app tiene 3 entornos configurados:

| Flavor | Uso | Archivo .env |
|--------|-----|-------------|
| `dev` | Desarrollo local | `.env.dev` |
| `qa` | Testing/QA | `.env.qa` |
| `prod` | Producción | `.env.prod` ⚠️ |

> ⚠️ `.env.prod` **no está en el repositorio** por seguridad. Solicítalo al líder del equipo.

## Comandos de Ejecución

```bash
# Desarrollo
flutter run --flavor dev --debug

# QA (testing)
flutter run --flavor qa --debug

# Producción
flutter run --flavor prod --release
```

## Generar APK

```bash
# APK de QA
flutter build apk --flavor qa --debug

# APK de Producción (firmado)
flutter build apk --flavor prod --release
```

Los APKs se generan en: `build/app/outputs/flutter-apk/`

## Versionamiento

La versión se gestiona en dos lugares que deben estar sincronizados:

1. **`pubspec.yaml`** → `version: MAJOR.MINOR.PATCH+BUILD_NUMBER`
2. **`android/app/build.gradle`** → `versionName` y `versionCode` en cada flavor

### Para subir versión:

1. Actualizar `version` en `pubspec.yaml` (ej: `1.0.9+109`)
2. Actualizar `versionName` y `versionCode` en `build.gradle` para cada flavor
3. Commit y tag:
   ```bash
   git add .
   git commit -m "Release v1.0.9"
   git tag v1.0.9
   ```
4. Generar APK: `flutter build apk --flavor prod --release`

---

## 🔐 Configuración de Firma (Release)

El APK de producción requiere firma con un keystore. Los siguientes archivos **NO están en el repositorio** y deben obtenerse del líder del equipo:

| Archivo | Ubicación | Descripción |
|---------|-----------|-------------|
| `upload-keystore.jks` | `C:\Users\TU_USUARIO\upload-keystore.jks` | Keystore de firma |
| `key.properties` | `android/key.properties` | Credenciales del keystore |
| `.env.prod` | Raíz del proyecto | Variables de entorno de producción |

### Pasos para configurar la firma:

1. **Obtener los archivos** del líder del equipo (drive compartido, etc.)

2. **Colocar el keystore** en tu carpeta de usuario:
   ```
   C:\Users\TU_USUARIO\upload-keystore.jks
   ```

3. **Crear `android/key.properties`** con este contenido (ajustar ruta y contraseñas):
   ```properties
   storePassword=CONTRASEÑA_DEL_KEYSTORE
   keyPassword=CONTRASEÑA_DEL_KEYSTORE
   keyAlias=upload
   storeFile=C:\\Users\\TU_USUARIO\\upload-keystore.jks
   ```

4. **Colocar `.env.prod`** en la raíz del proyecto

5. **Generar el APK firmado:**
   ```bash
   flutter build apk --flavor prod --release
   ```

> ⚠️ **IMPORTANTE**: Todos los desarrolladores deben usar el **mismo keystore**. Si se genera uno nuevo, los dispositivos no podrán actualizar la app sin desinstalar la versión anterior.

### Generar un nuevo keystore (solo si no existe uno):

```bash
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "C:\Users\TU_USUARIO\upload-keystore.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

---

## Estructura del Proyecto

```
├── lib/
│   ├── main.dart              # Punto de entrada, carga .env según flavor
│   ├── config/                # Configuración (Firebase, etc.)
│   ├── core/                  # Enums, tema, estilos
│   ├── features/              # Pantallas principales
│   ├── models/                # Modelos de datos
│   ├── providers/             # Providers (state management)
│   ├── routes/                # Rutas de navegación
│   ├── services/              # Servicios API
│   └── widgets/               # Widgets reutilizables
├── android/
│   ├── app/build.gradle       # Flavors, firma, versionamiento
│   └── key.properties         # ⚠️ No en git
├── .env.dev                   # Config entorno desarrollo
├── .env.qa                    # Config entorno QA
├── .env.prod                  # ⚠️ No en git
└── pubspec.yaml               # Dependencias y versión
```