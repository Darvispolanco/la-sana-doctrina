# Auditoría de integración: PR 101 y 126

Comparación de las ramas recovery/integrar-modulos-sobre-main y feature/exegesis-y-compartir-apk con la rama de integración fix/comentarios-exegesis-contextual.

## PR 101
Se localizaron 150 estudios en cada rama. Comparación textual por bloque Study, normalizando únicamente los límites del catálogo: 94 bloques iguales y 56 distintos. Una diferencia textual no implica por sí sola una mejora o un conflicto semántico. No sustituir el catálogo actual por el anterior. La modularización requiere trasladar los bloques vigentes a los módulos, revisar referencias y ejecutar pruebas antes de integrar. El PR 101 utiliza además pubspec 0.1.0+1 y un workflow anterior; no copiar estos archivos sobre la integración.

## PR 126
La rama declara 0.1.0+1 y el workflow utiliza 0.1.0+655 como base predeterminada del parche. La rama de integración utiliza 0.1.4 y 0.1.4+1078 como base predeterminada. No trasladar esos valores antiguos. Incluye tool/AndroidMainActivity.kt y cambios de flujo de publicación: los cambios nativos requieren una APK completa, no un parche Dart. Revisar el servicio de contenido y el manifiesto publicado antes de portar funciones. No fusionar automáticamente sobre la versión instalada.

## Estado
Auditoría documental; no se han integrado cambios de código de estos dos PR ni publicado un parche nuevo por esta revisión.

## Comparación funcional adicional del PR 126
- `lib/content_updates_tile.dart` es idéntico byte a byte en ambas ramas.
- `lib/content_update_service.dart` de integración contiene el método adicional `loadTextLatest`; no reemplazarlo por la versión anterior.
- El script de publicación de integración tiene 56 246 caracteres frente a 9 460 del PR 126. Revisar las diferencias antes de trasladar funciones; no sustituirlo íntegramente.
- El PR 126 incluye `_downloadLatestApk` y `_installApp`, ligados al canal nativo de Android. La rama actual utiliza `_shareApp`. No portar el canal nativo mediante un parche Dart.
- La integración tiene normalización de referencias bíblicas y categorías del diccionario que no deben perderse al incorporar cambios anteriores.
