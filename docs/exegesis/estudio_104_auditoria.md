# Auditoría de continuidad — Estudio 104 (Eclesiastés)

**Fecha:** 19 de diciembre de 2026  
**Repositorio:** `Darvispolanco/la-sana-doctrina`  
**Rama:** `fix/comentarios-exegesis-contextual`  
**PR:** [#133](https://github.com/Darvispolanco/la-sana-doctrina/pull/133)  
**HEAD de partida:** `a61078769bd3fc574b188301739056380a4f9b03`

## 1. Unidad asignada

El Estudio 103, sobre Proverbios, precede al Estudio 104, «Eclesiastés: la vida, la muerte y el sentido de la existencia delante de Dios». Se inspeccionaron la introducción y las diez secciones del Estudio 104. No se modificó `lib/study_data.dart` ni ningún documento de `assets/defensa_doctrinal/`.

## 2. Hueco exegético confirmado

El comentario `eclesiastes 5:10-20` ya menciona Eclesiastés 6:1-12 como referencia bíblica relacionada, pero no existe una ficha exegética con clave y alcance propios para ese intervalo. La mención como referencia cruzada no sustituye un comentario de alcance. El corpus maestro contenía entradas para Eclesiastés 1:1-18, 2:1-11, 2:12-17, 2:18-26, 3:1-22, 5:10-20, 7:1-4, 7:15-22, 7:23-28, 7:29, 8:10-17, 9:1-12 y 12:1-14; no contenía `eclesiastes 6:1-12`.

**Hueco confirmado:** Eclesiastés 6:1-12.

## 3. Implementación

Se creó `assets/exegesis/study_104_addendum.json` con una ficha de nueve apartados canónicos, referencias relacionadas y bibliografía académica:

- Bartholomew, *Ecclesiastes* (Baker Academic, 2009).
- Seow, *Ecclesiastes: A New Translation with Introduction and Commentary* (Anchor Bible 18C, Doubleday, 1997).
- Weeks, *Ecclesiastes 5–12: A Critical and Exegetical Commentary* (International Critical Commentary, T&T Clark, 2021).

Los datos editoriales se contrastaron con los catálogos de Baker Academic, Yale University Press y Bloomsbury/T&T Clark. La interpretación distingue los movimientos de 6:1-6, 6:7-9 y 6:10-12, y evita convertir la retórica sapiencial sobre descendencia y longevidad en juicios sobre personas que atraviesan pérdidas.

La ficha se conserva como addendum segmentado y se integra al resolver el corpus en `lib/main.dart`. Es la arquitectura ya utilizada para evitar reescribir el JSON maestro de varios megabytes. Se registró además la ruta en la allowlist y en el fallback offline de `ContentUpdateService`, en `scripts/publish_content.py` para incluir el addendum en el catálogo remoto y en `scripts/audit_exegesis_coverage.py` para que la cobertura global lo contabilice.

## 4. Validación y resultados

- JSON y esquema: nueve apartados, cada contenido superior a 120 caracteres, referencias y tres fuentes bibliográficas; clave única sin duplicado.
- Resolución: prueba de integración para la clave directa y Eclesiastés 6:7; prueba de allowlist y fallback offline.
- Auditoría de referencias: se verificaron las referencias de las diez secciones. Los 39 intervalos de Eclesiastés del inventario global aparecen cubiertos; también aparecen cubiertos los cruces del Estudio 104 con Salmo 90, Isaías 40, Juan 11, 1 Corintios 8 y 15, Génesis 1, Juan 1, Proverbios 1 y 9, Mateo 6 y Colosenses 3.
- CI #1630: **success**. `flutter analyze` terminó correctamente; **108 pruebas pasaron**; auditoría estricta de calidad, referencias bíblicas y catálogo de contenido correcta.
- Inventario global tras integrar el addendum: 4.836 intervalos bíblicos únicos, 14.152 versículos atómicos, 1.302 comentarios curados, 4.562 intervalos cubiertos y 274 pendientes en toda la colección. Los 274 pendientes no se atribuyen al Estudio 104.
- La ejecución #1630 no publicó parche: el paso Shorebird fue omitido deliberadamente porque el commit no llevaba la marca de publicación.

## 5. Estado

**Estudio 104: EN REVISIÓN hasta confirmar la publicación.** El cambio es Dart + asset JSON y no incorpora cambios nativos; se solicitará un parche sobre la versión base 0.1.4+1078. No se solicita merge ni publicación de APK/AAB.
