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

## 4. Validación preparada

- JSON: se construyó y validó el objeto antes de generar el archivo.
- Clave duplicada: la ficha no existía en el corpus maestro ni en los addenda inspeccionados.
- Esquema editorial: nueve pares título/contenido, cada contenido superior a 120 caracteres, referencias y tres fuentes bibliográficas.
- Resolución: prueba de integración para Eclesiastés 6:7, clave directa, merge del addendum y fallback de contenido.
- CI y auditoría global: pendientes de la ejecución posterior al commit.

## 5. Estado

**Estudio 104: EN REVISIÓN; no se marca terminado.** La publicación de un parche compatible deberá confirmarse con evidencia de Shorebird antes de cambiar el estado a terminado. No se solicita merge ni publicación de APK/AAB.
