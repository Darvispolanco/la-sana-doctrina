# La Sana Doctrina

<p align="center">
  <img src="assets/brand/la-sana-doctrina-portada.svg" alt="La Sana Doctrina — Conociendo más de Dios" width="100%">
</p>

<p align="center">
  <strong>Estudia la Palabra. Afirma la verdad. Defiende la fe con fundamento bíblico.</strong>
</p>

**La Sana Doctrina** es una aplicación Android desarrollada con Flutter para el estudio de las Escrituras, la formación doctrinal cristiana y la consulta de recursos bíblicos. Su enfoque doctrinal es trinitario: un solo Dios, Padre, Hijo y Espíritu Santo.

## Descargar para Android

<p align="center">
  <a href="https://github.com/Darvispolanco/la-sana-doctrina/releases/latest/download/LaSanaDoctrina-latest.apk"><strong>DESCARGAR LA SANA DOCTRINA — APK</strong></a>
</p>

- [Descarga directa de la última APK](https://github.com/Darvispolanco/la-sana-doctrina/releases/latest/download/LaSanaDoctrina-latest.apk)
- [Ver todas las versiones y sus notas](https://github.com/Darvispolanco/la-sana-doctrina/releases)
- [Consultar la suma SHA-256 de la APK](https://github.com/Darvispolanco/la-sana-doctrina/releases/latest/download/LaSanaDoctrina-latest.apk.sha256)

La descarga directa apunta a la publicación marcada como **Latest** en GitHub Releases. Al publicar una nueva versión con el mismo nombre de archivo, el enlace seguirá llevando a la versión más reciente.

### Versión publicada

- Versión de la aplicación: **0.1.4**
- Compilación base de distribución: **917**
- Identificador Android: `com.lasanadoctrina.la_sana_doctrina`
- Base registrada en Shorebird: **0.1.4+917**
- La APK de esa publicación es la base completa compatible con los parches Dart de esa línea de versión.

Para instalar manualmente, descarga la APK desde Android y ábrela con el instalador del dispositivo. Para actualizar una instalación existente, Android exige que la nueva APK conserve la misma firma de publicación. No desinstales la aplicación antes de intentar una actualización compatible, porque podrías perder los datos locales.

## Contenido y funciones

La aplicación integra los siguientes módulos y recursos:

- **Estudios bíblicos:** colección de estudios doctrinales y bíblicos, con lectura detallada.
- **Defensa:** materiales de apologética y defensa de la doctrina cristiana.
- **Evaluaciones:** cuestionarios para repasar y comprobar la comprensión de los contenidos.
- **Diccionario teológico:** términos y definiciones con referencias bíblicas.
- **Referencias bíblicas interactivas:** al tocar una cita reconocida se puede abrir el pasaje correspondiente.
- **Biblia sin conexión:** texto de la traducción Reina-Valera 1909 (RV1909) integrado en los recursos de la aplicación. La lectura de pasajes no depende de una conexión a Internet.
- **Lector de audio:** utiliza el motor de síntesis de voz disponible en Android; no descarga archivos de audio. Incluye controles de reproducción, pausa, reanudación y detención. Resalta la palabra que se está pronunciando y desplaza automáticamente el texto para mantenerla visible.
- **Búsqueda y elementos guardados:** herramientas para localizar y conservar contenido de la aplicación.
- **Actualizaciones parciales de contenido:** permiten incorporar recursos publicados sin tener que descargar una APK completa, cuando el recurso y la versión instalada son compatibles.
- **Contribuciones voluntarias:** sección para consultar los métodos externos habilitados para apoyar el proyecto. El uso educativo de la aplicación sigue siendo gratuito.

La Biblia integrada es RV1909. La aplicación puede mostrar referencias procedentes de otras ediciones, pero la lectura sin conexión se resuelve con el texto RV1909 y aplica ajustes de numeración conocidos cuando corresponde.

## Cómo funcionan las actualizaciones

La aplicación utiliza mecanismos distintos según el tipo de cambio:

### 1. Parches de código con Shorebird

Shorebird distribuye cambios compatibles de código Dart sobre una APK base ya instalada. La base de esta línea es **0.1.4+917**. Los parches no sustituyen una instalación base incompatible ni actualizan componentes nativos de Android.

### 2. Actualizaciones completas de la APK

Cuando un cambio requiere una nueva compilación —por ejemplo, modificaciones nativas, plugins nativos, permisos o componentes empaquetados— se publica una APK completa en [GitHub Releases](https://github.com/Darvispolanco/la-sana-doctrina/releases).

La aplicación consulta la última publicación, comprueba el número de compilación y descarga el archivo junto con su suma SHA-256. El servicio de descarga conserva los fragmentos parciales y utiliza solicitudes HTTP por rangos para intentar reanudar una descarga interrumpida. Antes de instalar, verifica la integridad del APK.

### 3. Actualizaciones de contenido

Los recursos compatibles se distribuyen mediante un catálogo de actualizaciones. Cada archivo se valida con su tamaño y suma SHA-256 antes de quedar disponible en el almacenamiento privado de la aplicación. Estas actualizaciones requieren conexión a Internet; el contenido ya integrado o descargado puede consultarse sin conexión.

**Importante:** un parche Shorebird, una actualización de contenido y una APK completa no son lo mismo. Si el cambio afecta Android nativo o la base instalada, será necesaria una nueva APK completa.

## Privacidad y funcionamiento

- La aplicación está diseñada para ofrecer sus recursos educativos sin publicidad.
- El lector de audio utiliza el servicio de voz del dispositivo.
- Los recursos bíblicos y de estudio incluidos localmente pueden consultarse sin conexión.
- La comprobación y descarga de actualizaciones, así como la apertura de servicios externos, requiere Internet.
- Las contribuciones se gestionan fuera de la aplicación mediante los proveedores o canales indicados en la sección correspondiente; la aplicación no procesa pagos bancarios.

Consulta la [política de privacidad del proyecto](https://darvispolanco.github.io/la-sana-doctrina/).

## Desarrollo y compilación

### Requisitos

- Flutter estable con Dart **3.10 o posterior**.
- Android SDK con plataforma de compilación y destino API 36.
- Java 21 para el flujo de compilación de GitHub Actions.

### Compilar localmente

Instala las dependencias y ejecuta el análisis y las pruebas:

```bash
flutter pub get
dart run scripts/export_content.dart
flutter analyze --no-fatal-infos
flutter test
```

Para compilar una APK de prueba en un entorno local:

```bash
flutter build apk --release
```

La APK local generada con ese comando no debe considerarse automáticamente equivalente a la APK oficial de distribución. La versión oficial se genera mediante el flujo de GitHub Actions, que configura la identidad Android, los recursos, la firma persistente y Shorebird.

### GitHub Actions

El flujo principal está en `.github/workflows/android.yml`. Ejecuta la preparación de Android, instala dependencias, prepara la Biblia sin conexión, exporta los contenidos, valida las referencias bíblicas, ejecuta `flutter analyze` y `flutter test`, y según la operación solicitada publica una APK completa o un parche Shorebird.

Para publicar una APK de producción se requiere una clave de firma persistente configurada en GitHub Actions Secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Para las operaciones Shorebird también se requiere `SHOREBIRD_TOKEN`. Estos secretos son privados: no deben incorporarse al código, al README ni a los registros del repositorio. La misma clave de firma debe conservarse para que Android permita actualizar instalaciones anteriores.

El flujo de publicación completa utiliza la versión de aplicación **0.1.4** y un número de compilación creciente. La operación de parche debe apuntar a la versión Shorebird exacta que está instalada en los dispositivos destinatarios.

## Contribuciones

Se aceptan propuestas de mejora, correcciones y reportes de errores mediante [GitHub Issues](https://github.com/Darvispolanco/la-sana-doctrina/issues) o pull requests. Los cambios doctrinales y bíblicos deben incluir referencias verificables y evitar afirmaciones o fuentes inventadas.

## Estado del proyecto

La aplicación cuenta con una APK Android de distribución en la versión **0.1.4**, compilación base **917**, y una integración activa de Shorebird para parches compatibles. El proyecto continúa en desarrollo; la publicación de nuevas funciones y la revisión editorial de los contenidos se realizan progresivamente.

---

Repositorio: [Darvispolanco/la-sana-doctrina](https://github.com/Darvispolanco/la-sana-doctrina)
