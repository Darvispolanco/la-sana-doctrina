# Auditoría de integración: PR 101, PR 126 y PR 133

Fecha de revisión: 2026-12-22. Rama de consolidación: `fix/comentarios-exegesis-contextual`.

## Objetivo de versión

Todos los cambios compatibles se prepararán como una sola entrega de la aplicación con versión visible `0.1.4`. No se publicarán APK intermedias por PR. Los cambios nativos se incorporan a la APK consolidada; los cambios Dart compatibles podrán recibir parches Shorebird después de establecer y verificar la nueva versión base.

## PR 101 — Catálogos y modularización

- La rama de consolidación ya contiene un catálogo de 150 estudios en `lib/study_data.dart`; la comprobación automatizada del catálogo pasó en GitHub Actions, ejecución 1664.
- La pantalla principal ya carga Defensa desde `assets/defensa_doctrinal/indice.json` y comprueba que el índice contenga exactamente 100 entradas.
- El PR 101 propone una segunda arquitectura de pantallas en `lib/screens/...` y una segunda implementación de Defensa en `lib/defensa_sana_doctrina.dart`. Esos archivos no existen en la rama de consolidación. No se copiarán como duplicados: la funcionalidad equivalente ya está implementada en `lib/main.dart`.
- Los documentos de trabajo de `docs/defensa_sana_doctrina/` se mantienen como material documental; no se deben mezclar con los recursos que carga la aplicación.
- La comparación histórica registró 94 bloques de estudio iguales y 56 con diferencias textuales. No sustituir el catálogo vigente por la versión anterior del PR.

**Decisión:** conservar el catálogo y las pantallas actuales; no integrar la refactorización duplicada del PR 101. Antes de cerrar el PR, revisar si algún documento histórico aporta contenido que no exista en los recursos actuales.

## PR 126 — Actualización e instalación de APK

- La rama de consolidación ya contiene `tool/AndroidMainActivity.kt`, con métodos nativos `enqueueDownload`, `queryDownload`, `removeDownload`, comprobación de permiso de instalación y apertura de ajustes.
- `lib/update_service.dart` ya implementa la comprobación de releases, descarga en segundo plano, recuperación del progreso, verificación SHA-256 e instalación del APK.
- El parche de PR 126 intenta llamar al método nativo `openLatestApkDownload`, pero ese método no existe en el canal Kotlin actual. No portar esa llamada sin corregirla: produciría un método no implementado.
- La ruta funcional ya existente es `AppUpdateService` y su `AppUpdateTile`; se conserva como mecanismo único de actualización completa.
- `lib/content_update_service.dart` de la rama de consolidación contiene más rutas de contenido y `loadTextLatest`; no reemplazarlo por la versión reducida del PR 126.
- Se retiró de la interfaz la acción de compartir la aplicación y el acceso manual redundante al estado de Shorebird. La comprobación de parches Shorebird continúa automática; la pantalla Acerca de conserva el control de actualización completa y la actualización de contenido.
- La etiqueta visible de versión en Acerca de se corrigió de `0.1.1` a `0.1.4`. El workflow construye el APK Shorebird con `--build-name=0.1.4` y el número de ejecución como build number; el parche apunta por defecto a la base instalada `0.1.4+1078`.

**Decisión:** conservar el servicio robusto de actualización y el puente nativo; no copiar el atajo defectuoso de PR 126. Los cambios nativos obligan a publicar una APK completa consolidada antes de depender de parches.

## PR 133 — Corpus exegético

- La rama contiene los complementos exegéticos, pruebas de calidad y el registro `assets/exegesis/study_coverage_progress.json`.
- GitHub Actions, ejecución 1664, terminó correctamente: auditoría de calidad, referencias bíblicas, cobertura exegética, catálogo, análisis Flutter y pruebas.
- Esa ejecución fue una compilación de validación; los pasos de publicación de APK Shorebird y de parche fueron omitidos. No equivale a una APK publicada ni a un parche desplegado.
- El registro de cobertura identifica el Estudio 110 como pendiente, con tres ámbitos exegéticos faltantes y una referencia que requiere normalización. No marcarlo completo sin incorporar y validar esos ámbitos.

## Cambios de consolidación aplicados en esta revisión

- Eliminada la acción de compartir la aplicación en la barra superior y en Acerca de.
- Eliminada la tarjeta manual de parche Shorebird redundante; la comprobación automática sigue en el arranque.
- Corregida la versión visible en Acerca de a `0.1.4`.
- Alineada la descripción del workflow con la base Shorebird `0.1.4+1078`.
- No se eliminó ningún PR ni rama y no se publicó una APK o un parche.

## Bloqueadores antes de la entrega única

1. PR 133 sigue divergido respecto de `main` (817 commits por delante y 47 por detrás en la comparación consultada); GitHub lo informa como no fusionable. Hay que reconciliar esos 47 commits y volver a ejecutar CI antes de integrar en `main`.
2. PR 101 debe cerrarse solo después de confirmar que sus documentos exclusivos están conservados o archivados y que sus funciones equivalentes permanecen cubiertas por pruebas.
3. PR 126 debe cerrarse solo después de confirmar que el flujo nativo de instalación y actualización de APK queda cubierto por pruebas y por la APK completa consolidada.
4. La publicación única debe generar una APK firmada con el mismo identificador de paquete y la clave compatible; después se verifica su build number, checksum y disponibilidad en GitHub/Uptodown.

No se debe declarar finalizada la consolidación hasta completar estos puntos.
