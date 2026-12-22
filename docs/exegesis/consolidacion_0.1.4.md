# Consolidación exegética para La Sana Doctrina 0.1.4

## Base de integración
Esta rama parte del `main` vigente, que ya contiene la versión 0.1.4, el lector TTS sincronizado, el actualizador Android y la verificación SHA-256. No se reintroduce la historia antigua de la rama #133 ni se reemplazan esos componentes.

## Corpus consolidado
- Corpus original de `main`: 564 comentarios.
- Comentarios exclusivos de la rama exegética: 523.
- Segmentos complementarios y reparaciones editoriales: 263 claves.
- Resultado tras aplicar la precedencia de fuentes: 1,328 claves únicas.
- Todas las entradas consolidadas pasan la comprobación estructural de nueve secciones, referencias bíblicas y bibliografía en lista.
- Se conservaron los comentarios de `main` cuando correspondía y se aplicaron después las adiciones específicas y las reparaciones editoriales. Los solapamientos se resuelven por precedencia; no quedan claves duplicadas en el mapa cargado.

## Corrección editorial
Cuatro entradas del archivo de reparaciones tenían un resumen exegético en el campo de bibliografía. Se corrigieron con referencias bibliográficas identificables para Amós, Génesis, Éxodo y Hebreos.

## Cobertura por estudio
El registro de cobertura se conserva en `coverage_progress.json`. Los estudios 105–109 figuran completos en el registro. El Estudio 110 continúa pendiente: Deuteronomio 31:24–26, Nehemías 8:1–8 y Salmo 119:89 requieren ámbitos independientes, y Judas 3 requiere normalización. No se marca completo sin volver a ejecutar la auditoría.

## Distribución
Los tres segmentos adicionales se cargan desde el servicio de contenido actualizable. La publicación remota los incorpora al manifiesto. El objetivo es una sola entrega consolidada 0.1.4, no una APK por cada PR.


## Resultado de integración
- PR #137 se fusionó mediante squash en `main` con commit `3eace35bbc4b6149fd4e56fa44215f6d421a1b6c`.
- GitHub Actions #1670 terminó correctamente: análisis Flutter, pruebas, auditoría de referencias bíblicas y catálogo de contenido pasaron.
- Las etapas de APK y Shorebird se omitieron; no se creó ni publicó un artefacto nuevo.
- PR #101, #126 y #133 se cerraron como sustituidos por la consolidación.
- El Estudio 110 continúa pendiente; el detalle actualizado está en `coverage_progress.json`.


## Parche Shorebird
Se solicita un parche Dart sobre la versión instalada `0.1.4+1078`. Los cambios de esta consolidación no modifican Kotlin, Gradle, permisos ni identificador de paquete. Los tres segmentos exegéticos ya se publicaron como contenido remoto en GitHub Pages; el parche se limita al cargador Dart y su allowlist. El resultado de Shorebird se registrará después de completar el workflow.
