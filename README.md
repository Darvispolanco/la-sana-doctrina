# La Sana Doctrina

<p align="center">
  <img src="assets/brand/la-sana-doctrina-portada.svg" alt="La Sana Doctrina — Conociendo más de Dios" width="100%">
</p>

<p align="center">
  <strong>Estudia la Palabra. Afirma la verdad. Defiende la fe con fundamento bíblico.</strong>
</p>

Aplicación Flutter para formación bíblica y defensa de la doctrina cristiana, con énfasis en la enseñanza trinitaria: un solo Dios, Padre, Hijo y Espíritu Santo.

## Descargar la aplicación para Android

**[Descargar La Sana Doctrina (APK)](https://github.com/Darvispolanco/la-sana-doctrina/releases/latest/download/LaSanaDoctrina-latest.apk)**

También puedes consultar [todas las versiones publicadas](https://github.com/Darvispolanco/la-sana-doctrina/releases). Descarga el APK desde un dispositivo Android y ábrelo para instalar o actualizar la aplicación. Para recibir parches de código de Shorebird, conserva instalada una versión base compatible.

## Módulos disponibles en el código

- **Estudios bíblicos:** catálogo de 150 estudios, con búsqueda y lectura detallada.
- **Defensa de la doctrina:** 100 documentos Markdown cargados desde los recursos de la aplicación, con búsqueda y opción de guardar.
- **Diccionario teológico:** catálogo ampliado de 658 términos con definiciones, contexto y referencias bíblicas.
- **Evaluaciones:** 50 evaluaciones de 20 preguntas cada una. La curación editorial de las preguntas sigue en proceso; el número total no significa que todos los reactivos hayan sido revisados individualmente.
- **Guardados:** conserva localmente los identificadores de estudios y documentos de Defensa mediante `shared_preferences`.
- **Sin publicidad:** se retiró Google Mobile Ads y la aplicación no muestra banners ni solicita consentimiento publicitario.
- **Uso sin conexión:** los estudios, documentos de Defensa, diccionario y Biblia RV1909 están incluidos como recursos locales. La comprobación y descarga de actualizaciones requiere conexión.

No se incluye una sección de enseñanzas en audio ni una traducción bíblica completa integrada.


## Modelo de actualizaciones

- **Parches de contenido:** el catálogo incremental permite descargar recursos individuales (estudios, Defensa, evaluaciones, diccionario, Biblia y recursos compatibles) sin reinstalar el APK. Cada archivo se valida por tamaño y SHA-256 y se conserva en el almacenamiento privado.
- **Cambios de código Dart:** el flujo de Shorebird ya está incorporado en GitHub Actions. La activación operativa requiere inicializar el identificador de la aplicación y configurar la credencial privada de CI. La primera APK base de Shorebird debe instalarse como una versión completa; después, los cambios compatibles de Dart podrán llegar como parches.
- **Cambios nativos de Android, permisos, plugins nativos o recursos empaquetados:** requieren una nueva versión completa de la aplicación. Ningún sistema de parches Dart puede sustituir ese requisito.

## Contribuciones voluntarias

El proyecto se orienta a mantenerse gratuito y sin publicidad. La recepción de donaciones mediante LAFISE queda pendiente de configurar con los datos oficiales de recepción y la supervisión de un adulto responsable. La aplicación no procesa pagos ni almacena datos bancarios.

## Requisitos

- Flutter estable compatible con Dart 3.10 o posterior.
- Android SDK para compilar y ejecutar localmente.

## Compilación desde GitHub Actions

El flujo `.github/workflows/android.yml` instala Flutter y Java 21, genera el proyecto Android si todavía no existe en el repositorio, configura Android, ejecuta análisis y pruebas y publica APK con nombres únicos, número de compilación creciente y SHA-256. Cuando `shorebird.yaml`, `SHOREBIRD_TOKEN` y la firma persistente están disponibles, genera una APK de lanzamiento registrada en Shorebird; de lo contrario conserva la compilación de depuración habitual.

El APK de depuración es exclusivamente para pruebas y no debe usarse como actualización de una instalación de producción. El APK de producción solo se genera cuando están configurados los cuatro GitHub Actions Secrets de firma persistente: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` y `ANDROID_KEY_PASSWORD`. Si faltan, el flujo publica únicamente el APK de depuración y omite el APK de producción para evitar entregar una compilación firmada con una clave temporal que no pueda actualizar la instalación anterior. Todas las versiones de producción deben usar el mismo keystore. No se debe subir el keystore ni sus contraseñas al repositorio. La publicación en Google Play requiere además un AAB firmado y la configuración correspondiente de Play App Signing.


### Activación de parches de código con Shorebird

1. Un administrador autorizado de la cuenta Shorebird debe crear una clave de CI y guardarla en GitHub como Actions Secret con el nombre exacto `SHOREBIRD_TOKEN`. La clave no debe escribirse en archivos del repositorio, mensajes ni registros.
2. Ejecutar manualmente el workflow **Initialize Shorebird** desde la pestaña Actions. Este crea el identificador de la app, registra `shorebird.yaml` en `pubspec.yaml` y confirma ambos archivos en la rama principal sin reemplazar un identificador existente.
3. Verificar que estén configurados los cuatro secretos de firma Android indicados arriba y ejecutar **Build Android APK** con la operación `build`. La salida `*-shorebird.apk` es la primera versión base compatible con Code Push; debe instalarse completa en los dispositivos.
4. Para enviar un cambio posterior de Dart, ejecutar **Build Android APK** con la operación `patch` e introducir la versión exacta de Shorebird que se quiere actualizar. El número de versión generado por el flujo es `0.1.0+<número de ejecución>`.

La integración de CI queda preparada, pero no puede crear la aplicación ni publicar la primera versión hasta que la credencial privada esté configurada. Los parches solo actualizan código Dart; cambios nativos, plugins, permisos y recursos empaquetados siguen necesitando una nueva APK completa.

## Publicación en Google Play

Antes de publicar se debe completar la revisión editorial y doctrinal, probar la aplicación en dispositivos Android reales, definir la firma de lanzamiento, generar un Android App Bundle firmado, revisar la política de privacidad y completar la ficha de Play Console.

El identificador Android configurado por el flujo es `com.lasanadoctrina.la_sana_doctrina`.

## Estado

El proyecto continúa en preparación para su publicación. La rama principal contiene la integración del trabajo del pull request #117. La publicación en Google Play todavía requiere completar las declaraciones de Play Console, la revisión de privacidad y la ficha final de la aplicación.
