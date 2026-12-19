# Actualización de progreso — 19 de diciembre de 2026

- Siguiente unidad auditada en el orden del catálogo: **Estudio 104 — Eclesiastés**.
- Hueco exegético confirmado: **Eclesiastés 6:1-12**. El pasaje aparecía como referencia relacionada en el comentario de Eclesiastés 5:10-20, pero no tenía ficha de alcance propio.
- Se añadió una ficha de nueve apartados en `assets/exegesis/study_104_addendum.json`, integrada en el resolvedor y en el fallback offline; el JSON maestro se conserva segmentado para evitar reescribir varios megabytes.
- Se añadieron pruebas de resolución y allowlist; `scripts/publish_content.py` incorpora el addendum al catálogo remoto y `scripts/audit_exegesis_coverage.py` lo suma al inventario global. Auditoría detallada: `docs/exegesis/estudio_104_auditoria.md`.
- No se modificaron fuentes de Estudios ni Defensa.
- CI #1630: **correcto**; 108 pruebas pasaron, análisis Flutter correcto, auditoría bíblica y catálogo de contenido correctos. Cobertura global: 4.836 intervalos únicos, 14.152 versículos atómicos, 1.302 comentarios; 4.562 intervalos cubiertos y 274 pendientes en el conjunto completo.
- Estado: **EN REVISIÓN**. Las referencias del Estudio 104 quedaron cubiertas en el inventario; no se declara terminado hasta verificar publicación Shorebird. No se publica APK/AAB ni se fusiona el PR.

---

# Registro de ejecución — 15 de diciembre de 2026 (workflow #1099)

- HEAD revisado: `46b2d9de4cd6bc04dbdd7ec5bd02547fe5af9614`.
- CI: [workflow #1099](https://github.com/Darvispolanco/la-sana-doctrina/actions/runs/49613363447), job `Compile Flutter APK`: **success**. Pasaron análisis Flutter, pruebas, auditoría estricta de calidad, auditoría bíblica RV1909, auditoría de cobertura exegética y validación del catálogo.
- Inventario exegético #1099: 111 archivos fuente; 19.953 ocurrencias; 5.283 intervalos únicos; 4.349 cubiertos; 934 pendientes; 108 parciales (incluidos en los pendientes); 14.288 versículos atómicos, 8.071 cubiertos y 6.217 pendientes; 592 comentarios curados; 0 referencias extraídas inválidas y 0 alcances inválidos en el corpus.
- Artefacto: `exegesis-coverage-1099`, artifact_id `16914789133`.
- Shorebird: el log confirma **`Published patch 2 (Android)!`**, release base `0.1.4+1078`, publicado en el canal estable. La publicación corresponde al HEAD indicado; no se publicó APK/AAB ni se fusionó el PR.
- Continuidad: el Estudio 02, **«La naturaleza de Dios»**, fue inspeccionado íntegramente como siguiente unidad de la colección de Estudios. No se ha añadido comentario nuevo ni se declara terminado: el inventario de cobertura es por intervalos/fuentes, no asigna cada intervalo pendiente a un número de estudio; la cola literaria anterior también advierte que sus candidatos requieren clasificación contextual. El primer pendiente del artefacto #1099 es Job 1–2 (3 ocurrencias, 2 archivos fuente: diccionario y catálogo de estudios), pero no debe adjudicarse al Estudio 02 sin resolver su unidad literaria y correspondencia exacta.
- Siguiente paso obligatorio: auditar individualmente las referencias del Estudio 02 contra `missing[]` del artefacto #1099, resolver límites literarios y priorizar solo la primera referencia realmente no cubierta; ampliar una entrada existente si corresponde, sin duplicar.
- Estado del Estudio 02: **PENDIENTE**. No se modificaron `lib/study_data.dart` ni archivos de Defensa.

---

# Actualización de auditoría — 11 de diciembre de 2026 (HEAD 0074b354bb8cac609a297dad3ebf72df411b47e3)

Esta sección reemplaza cualquier cifra anterior como fotografía vigente. La PR #133 sigue abierta y sin fusionar.

- Workflow #1000: [ejecución 48716768494](https://github.com/Darvispolanco/la-sana-doctrina/actions/runs/48716768494), sobre el HEAD indicado.
- Artefacto exegético: `exegesis-coverage-1000`, artifact_id `16488608169`, ligado al mismo SHA.
- Auditoría bíblica estricta: **PASS**. Auditoría de cobertura exegética: **PASS**. Exportación y subida del inventario: **PASS**.
- Gate editorial independiente `audit_content_quality.py --strict`: **FAIL**. No impidió que se ejecutaran las auditorías bíblica y exegética. No debe confundirse con un fallo del auditor de cobertura.
- El job no publicó APK/AAB: todos los pasos de publicación aparecen como `skipped`.

## Métricas vigentes del artefacto #1000

| Métrica | Valor |
|---|---:|
| Archivos fuente | 111 |
| Ocurrencias de citas | 19.960 |
| Formas de referencia | 5.362 |
| Intervalos únicos normalizados | 5.283 |
| Intervalos cubiertos íntegramente | 4.033 |
| Intervalos pendientes | 1.250 |
| Intervalos parcialmente cubiertos (subconjunto de pendientes) | 113 |
| Versículos atómicos únicos | 14.261 |
| Versículos atómicos cubiertos | 6.754 |
| Versículos atómicos pendientes | 7.507 |
| Comentarios curados | 445 |
| Formas cubiertas / pendientes | 4.090 / 1.272 |
| Referencias extraídas inválidas | 0 |

Cobertura por intervalos: **76,34 %** (4.033/5.283). Las 113 referencias parciales no se suman a las 1.250 pendientes: son un subconjunto de ellas.

## Estructura del corpus en el HEAD vigente

La lectura directa de `assets/exegesis/passage_commentaries.json` confirma **445 comentarios**, todos con bibliografía y exactamente nueve secciones. **434** usan los nueve encabezados canónicos en orden; **11** tienen nueve secciones pero títulos especializados/alternativos que requieren normalización editorial cuidadosa. No faltan bibliografías en las 445 entradas. La normalización de esos 11 casos no debe hacerse por sustitución ciega: primero se debe verificar que el contenido de cada sección corresponda al apartado canónico.

Las 11 referencias con encabezados alternativos detectadas son: Juan 14:16-26; Deuteronomio 6:4; Mateo 3:16-17; Hechos 5:3-4; Colosenses 2:9; Juan 15:26; Juan 20:28; Efesios 1:3-14; Filipenses 2:5-11; Colosenses 1:15-20; Juan 16:13-15.

## Estado de la selección literaria

El artefacto #1000 conserva el inventario completo `missing[]` (1.272 entradas). La revisión reproducible de sus primeros 112 intervalos sigue siendo una **preselección**, no una certificación de 100 unidades literarias. Las fusiones por solapamiento directo y los desgloses de bloques amplios deben registrarse por separado. En particular, se deben dividir por escenas/discursos Génesis 12; Génesis 6–9; Números 22–24; Éxodo 19–24; Éxodo 28–29; Job 38–42; Hechos 19; Lucas 24; Tito 1; 2 Corintios 8–9; Eclesiastés 2 y 1 Reyes 22. Los versículos aislados deben ampliarse a su dicho, estrofa, oráculo, diálogo o escena, y no convertirse automáticamente en una unidad autónoma.

**No se declara completada la selección de 100 unidades reales ni se autoriza todavía redactar un lote nuevo.** El siguiente paso es producir un registro candidato por candidato con clasificación (confirmar, ajustar límites, dividir, fusionar o excluir), rango final, género, justificación contextual, referencias `missing[]` cubiertas y número de fuentes. Si tras esa revisión hay menos de 100 unidades coherentes, se amplía la cola en el orden de prioridad del artefacto #1000. Solo después se inicia la redacción.

---

# Estado vigente de la tarea — 9 de diciembre de 2026

> Auditoría reproducible del workflow #944, ejecutada sobre el commit `1d25842c03a1aead29d8bb6db6cfa3ccbb80c80f`, antes del lote editorial incorporado en `5deafcb508833e6c334fc41d5cf95bf2951a1bd2`. Las cifras de cobertura que siguen son la línea base auditada, no deben presentarse como métricas posteriores al nuevo comentario hasta regenerar el artefacto.

- Rama: `fix/comentarios-exegesis-contextual`; PR [#133](https://github.com/Darvispolanco/la-sana-doctrina/pull/133), abierto y sin fusionar.
- HEAD del inventario #944: `1d25842c03a1aead29d8bb6db6cfa3ccbb80c80f`.
- Corpus en ese HEAD: **227 comentarios curados**.
- Auditoría #944: **111 archivos fuente**, 19.960 ocurrencias de citas, 5.362 formas de referencia, 5.283 intervalos normalizados; 1.845 intervalos completamente cubiertos, 251 parcialmente cubiertos y 3.438 sin cobertura íntegra.
- Versículos atómicos: 14.261 únicos; 2.104 cubiertos. Referencias extraídas inválidas: **0**.
- La ejecución #944 terminó correctamente, pero su único job fue `Compile Flutter APK`; no equivale a una validación completa de pruebas ni certifica calidad exegética.
- Lote incorporado después de esa auditoría: comentario nuevo **Lucas 24:1-12**, unidad literaria del sepulcro vacío y anuncio pascual, con nueve secciones editoriales y bibliografía de Fitzmyer, Bock y Green. Commit: `5deafcb508833e6c334fc41d5cf95bf2951a1bd2`. El corpus queda en **228 comentarios**; cobertura posterior aún no recalculada.
- No se modificaron `lib/study_data.dart`, `assets/defensa_doctrinal/`, Evaluaciones ni Diccionario.
- Artefacto de auditoría: [exegesis-coverage-944](https://github.com/Darvispolanco/la-sana-doctrina/actions/runs/48459484302).

## Próximo paso obligatorio

Regenerar la auditoría desde el nuevo HEAD para medir el efecto de Lucas 24:1-12 y reconstruir la cola editorial. Continuar priorizando intervalos parciales de alta recurrencia, ampliar comentarios existentes cuando sea editorialmente correcto y crear entradas nuevas solo para unidades literarias distintas. No usar cifras de inventarios anteriores como si fueran vigentes.

---

# Backlog editorial exegético — La Sana Doctrina

> Plan de trabajo basado en el inventario #864. No contiene comentarios exegéticos nuevos y no modifica los estudios, los documentos de Defensa ni el corpus de comentarios.

## 1. Base documental y vigencia

- Repositorio: [Darvispolanco/la-sana-doctrina](https://github.com/Darvispolanco/la-sana-doctrina).
- Rama: `fix/comentarios-exegesis-contextual`. PR: [#133](https://github.com/Darvispolanco/la-sana-doctrina/pull/133).
- Inventario: artefacto `exegesis-coverage-864`, ejecución [#864](https://github.com/Darvispolanco/la-sana-doctrina/actions/runs/47982956621), generado desde `042c5e04b69ad4eede2f7897a561c9e2c37c78cf`.
- Fuentes actuales revisadas en la rama: `lib/study_data.dart`, `assets/defensa_doctrinal/indice.json` y `assets/exegesis/passage_commentaries.json`, commit de revisión `7df2dc936c177e43b26c28a968b1c8efba8230ca`.
- Recuento de fuente actual: 150 estudios numerados únicos (01–150), 100 documentos en el índice de Defensa y 96 claves en el corpus exegético.
- **Desfase de cobertura:** entre el commit del artefacto #864 y el commit revisado hay cuatro commits. El diff muestra cambios en `passage_commentaries.json` (+24/-22 líneas), el auditor (+55/-16) y sus pruebas. Por ello, las cifras #864 son una fotografía verificable, no una medición recalculada sobre el corpus actual. Antes de redactar comentarios se debe regenerar el inventario sobre el commit vigente.

## 2. Resumen cuantitativo verificado (#864)

| Métrica | Valor |
|---|---:|
| Archivos fuente examinados | 101 |
| Ocurrencias de citas | 17.607 |
| Formas de referencia detectadas | 5.090 |
| Intervalos bíblicos únicos normalizados | 5.014 |
| Intervalos completamente cubiertos | 736 |
| Intervalos sin cobertura íntegra | 4.278 |
| De los pendientes: con cobertura parcial en algún versículo | 237 |
| De los pendientes: sin ningún versículo cubierto | 4.041 |
| Versículos atómicos únicos | 14.050 |
| Versículos atómicos cubiertos | 628 |
| Versículos atómicos pendientes | 13.422 |
| Comentarios curados contabilizados | 96 |
| Formas sin cobertura / formas cubiertas | 4.351 / 739 |
| Formas extraídas inválidas | 0 |

**Unidad de conteo:** intervalo normalizado, no forma textual. Las 5.090 formas se reducen a 5.014 intervalos; hay 76 intervalos que agrupan más de una forma. Las 4.351 formas sin cobertura no son 4.351 pasajes. Las referencias compuestas o equivalentes deben resolverse antes de crear una ficha editorial.

## 3. Agrupación y estados editoriales

El artefacto registra intervalos y versículos, pero no establece límites de perícopa literaria. Para no inventar límites, las prioridades se agrupan provisionalmente por libro/capítulo y se conserva el rango exacto. La segmentación final debe revisar género, estructura, conectores, cambio de escena o interlocutor, unidad argumental y contexto anterior/posterior.

- **Pendiente íntegro:** ningún versículo del intervalo figura cubierto en el inventario atómico #864.
- **Pendiente parcial:** uno o más versículos están cubiertos, pero no el intervalo completo. Revisar primero el alcance de la entrada existente y completar solo la porción ausente; no crear un comentario paralelo.
- **Cubierto:** intervalo completo marcado como cubierto; no entra en la cola de redacción.

Un intervalo que cruza capítulos se asigna editorialmente al capítulo inicial, conservando su extremo final. No se debe contar de nuevo al aparecer en el contexto del capítulo siguiente.

## 4. Prioridad inmediata: intervalos parcialmente cubiertos

Estos casos requieren auditoría del comentario ya existente antes de cualquier ampliación. La frecuencia y el número de archivos fuente indican recurrencia, no importancia doctrinal.

| Referencia normalizada | Ocurrencias | Fuentes | Archivos de origen |
|---|---:|---:|---|
| Hebreos 1:1-14 | 28 | 13 | Defensa: 046_socinianismo; 054_testigos_de_jehova_origen; 055_identidad_de_jesus_segun_testigos_de_jehova; 058_cristadelfianos; 064_iglesia_ni_cristo; 083_deidad_eterna_del_hijo; estudios 012, 013, 014, 020, 024, 027; Estudios |
| Romanos 8:1-39 | 24 | 6 | Defensa: 040_bogomilismo; 041_catarismo; 058_cristadelfianos; 071_neognosticismo_contemporaneo; estudio 007; Estudios |
| Gálatas 5:16-25 | 22 | 4 | Defensa: 097_persona_y_obra_del_espiritu_santo; 098_salvacion_por_gracia_mediante_la_fe; estudio 016; Estudios |
| Juan 1:1-51 | 21 | 13 | Defensa: 046_socinianismo; 048_unitarismo_historico; 055_identidad_de_jesus_segun_testigos_de_jehova; 058_cristadelfianos; 062_distincion_entre_trinidad_y_modalismo; 064_iglesia_ni_cristo; 091_trinidad_en_el_antiguo_testamento; 094_preexistencia_y_eternidad_de_cristo; estudios 010, 013, 017, 037; Estudios |
| Gálatas 5:22-25 | 21 | 1 | Estudios |
| Hechos 2:1-47 | 19 | 4 | Defensa: 061_pentecostalismo_del_nombre_de_jesus; 063_bautismo_en_el_nombre_de_jesus; estudio 038; Estudios |
| Romanos 3:21-28 | 18 | 6 | Defensa: 050_reforma_protestante_y_controversias; 079_errores_en_la_ensenanza_de_la_gracia; estudios 005, 012, 020; Estudios |
| Juan 5:18-23 | 17 | 6 | Estudios; Defensa/estudios: 010, 012, 024, 025, 027 |
| Santiago 1:13-17 | 15 | 3 | Defensa: 040_bogomilismo; estudio 017; Estudios |
| Colosenses 1:1-29 | 12 | 10 | Defensa: 040_bogomilismo; 049_universalismo_cristiano; 055_identidad_de_jesus_segun_testigos_de_jehova; 058_cristadelfianos; estudios 013, 017, 022, 024, 027; Estudios |
| Juan 14:1–16:33 | 11 | 8 | Defensa: 056_espiritu_santo_segun_testigos_de_jehova; 058_cristadelfianos; 062_distincion_entre_trinidad_y_modalismo; estudios 023, 026, 028, 029; Estudios |
| Juan 5:1-47 | 11 | 6 | Defensa: 048_unitarismo_historico; 055_identidad_de_jesus_segun_testigos_de_jehova; 062_distincion_entre_trinidad_y_modalismo; estudios 007, 025; Estudios |
| Romanos 3:9-23 | 11 | 5 | Defensa: 057_ciencia_cristiana; 078_salvacion_por_merito_humano; 096_obra_redentora_de_cristo; 098_salvacion_por_gracia_mediante_la_fe; Estudios |
| Romanos 6:1-23 | 11 | 3 | Defensa: 079_errores_en_la_ensenanza_de_la_gracia; estudio 005; Estudios |
| Judas 1:3-4 | 10 | 4 | Defensa: 051_revelacion_adicional_y_autoridad_biblica; estudios 002, 020; Estudios |

## 5. Prioridad inmediata: intervalos íntegramente pendientes

Estos intervalos no muestran versículos cubiertos en el snapshot. Antes de redactar, contrastar si alguno está contenido en un comentario de alcance mayor o si sus menciones contextuales requieren realmente una ficha independiente.

| Referencia normalizada | Ocurrencias | Fuentes | Archivos de origen |
|---|---:|---:|---|
| Levítico 16:1-34 | 22 | 1 | Estudios |
| Marcos 1:14-15 | 21 | 2 | Defensa: 099_arrepentimiento_y_conversion; Estudios |
| Mateo 25:31-46 | 20 | 4 | Defensa: 040_bogomilismo; 049_universalismo_cristiano; 074_universalismo_contemporaneo; Estudios |
| Malaquías 3:6 | 20 | 1 | Estudios |
| Romanos 14:1-23 | 19 | 8 | Defensa: 044_husitas; 076_legalismo_religioso; 079_errores_en_la_ensenanza_de_la_gracia; estudios 009, 012, 016, 020; Estudios |
| Mateo 7:15-20 | 19 | 7 | Defensa: 067_movimientos_apostolicos_y_profeticos; estudios 002, 003, 005, 009, 010; Estudios |
| Mateo 26:36-46 | 19 | 6 | Defensa: 066_movimiento_palabra_de_fe; 082_divinidad_del_padre; 089_distincion_entre_padre_e_hijo; estudios 031, 033; Estudios |
| Hechos 2:38 | 19 | 4 | Defensa: 061_pentecostalismo_del_nombre_de_jesus; 063_bautismo_en_el_nombre_de_jesus; 087_mateo_28_19_nombre_del_padre_hijo_espiritu; Estudios |
| Mateo 28:2 | 19 | 4 | Estudios; estudios 021, 027, 028 |
| Hechos 3:19 | 19 | 3 | Defensa: 099_arrepentimiento_y_conversion; estudio 006; Estudios |
| Gálatas 3:26-29 | 19 | 2 | Defensa: 063_bautismo_en_el_nombre_de_jesus; Estudios |
| Romanos 2:4 | 19 | 2 | Defensa: 099_arrepentimiento_y_conversion; Estudios |
| Santiago 2:14-26 | 18 | 6 | Defensa: 050_reforma_protestante_y_controversias; 078_salvacion_por_merito_humano; 098_salvacion_por_gracia_mediante_la_fe; 099_arrepentimiento_y_conversion; estudio 010; Estudios |
| Hechos 8:1-40 | 18 | 4 | Defensa: 061_pentecostalismo_del_nombre_de_jesus; 063_bautismo_en_el_nombre_de_jesus; estudios 006, 013 |
| Hebreos 10:10-14 | 18 | 3 | Defensa: 052_santos_de_los_ultimos_dias_historia; 096_obra_redentora_de_cristo; Estudios |
| Éxodo 3:14 | 18 | 2 | Defensa: estudio 024; Estudios |
| Gálatas 2:16 | 18 | 2 | Defensa: estudio 012; Estudios |
| Juan 14:1 | 18 | 2 | Defensa: 087_mateo_28_19_nombre_del_padre_hijo_espiritu; Estudios |
| Juan 14:6 | 18 | 2 | Defensa: 074_universalismo_contemporaneo; Estudios |
| Romanos 8:31-39 | 18 | 2 | Defensa: 098_salvacion_por_gracia_mediante_la_fe; Estudios |

## 6. Agrupaciones de contexto con mayor demanda

El ranking combina ocurrencias de intervalos pendientes y amplitud de fuentes dentro del capítulo. Es una cola para revisión editorial, no una delimitación definitiva de perícopas.

| Grupo provisional | Ocurrencias | Intervalos pendientes | Fuentes distintas | Motivo |
|---|---:|---:|---:|---|
| Hechos 2 | 162 | 40 | 13 | Mayor recurrencia y amplia dispersión; además contiene intervalos parciales y completos |
| Juan 14 | 154 | 34 | 43 | Alta concentración de fuentes y múltiples rangos superpuestos |
| Romanos 8 | 116 | 29 | 27 | Repetición en Estudios y Defensa; separar rangos parciales |
| Santiago 1 | 115 | 27 | 8 | Muchas referencias relacionadas; delimitar unidades literarias |
| Colosenses 3 | 98 | 30 | 2 | Revisar rangos y solapamientos dentro del capítulo |
| Romanos 3 | 96 | 31 | 16 | Alta recurrencia y varios rangos con distinto alcance |
| Hebreos 10 | 90 | 24 | 5 | Relevancia transversal y concentración de citas |
| Romanos 14 | 87 | 19 | 11 | Diversidad de fuentes y contexto argumental continuo |
| Hechos 8 | 82 | 29 | 12 | Múltiples fuentes; diferenciar narrativa completa de episodios |
| Santiago 2 | 79 | 21 | 7 | Revisar la unidad argumental y los límites de cada rango |
| Lucas 22 | 77 | 16 | 6 | Contexto narrativo de la pasión; evitar segmentación arbitraria |
| Romanos 1 | 76 | 29 | 4 | Agrupar por desarrollo argumental, no por cita aislada |
| Mateo 7 | 75 | 16 | 9 | Distinguir unidades del discurso sin duplicar versículos |
| Apocalipsis 22 | 73 | 21 | 4 | Revisar el cierre literario del libro y el alcance de las citas |
| Hechos 20 | 69 | 23 | 8 | Contexto del discurso de despedida; conservar la unidad discursiva |

## 7. Equivalencias y revisión manual

El snapshot detecta 76 intervalos que reúnen más de una forma de referencia. Deben considerarse una sola unidad de trabajo cuando la equivalencia se confirme. Ejemplos comprobados en el inventario:

- `1 Corintios 5` y `1 Corintios 5:1-13`.
- `1 Corintios 7` y `1 Corintios 7:1-40`.
- `1 Corintios 8` y `1 Corintios 8:1-13`.
- `1 Corintios 12` y `1 Corintios 12:1-31`.
- `1 Corintios 13` y `1 Corintios 13:1-13`.
- `1 Corintios 14` y `1 Corintios 14:1-40`.
- `1 Corintios 15` y `1 Corintios 15:1-58`.
- `2 Juan 7` y `2 Juan 1:7`.
- `2 Pedro 2` y `2 Pedro 2:1-22`.
- `Colosenses 2` y `Colosenses 2:1-23`.

Revisión manual obligatoria:

1. En libros de un solo capítulo, confirmar la equivalencia entre referencia abreviada y capítulo 1 (por ejemplo, 2 Juan 7 / 2 Juan 1:7).
2. En referencias de capítulo completo frente a rangos explícitos, comprobar que el rango cubre exactamente el capítulo según la versificación utilizada.
3. En rangos que cruzan capítulos o cadenas abreviadas, revisar los extremos en el texto bíblico; no dividir ni fusionar por heurística.
4. Contrastar diferencias entre tradiciones de versificación y la edición citada en cada fuente. El corpus declara RV1909 para consulta sin conexión; no cambiar las citas originales.
5. Una referencia detectada en muchos documentos no exige comentarios separados: registrar una ficha común y enlazar desde cada fuente.

## 8. Secuencia de ejecución recomendada

1. Ejecutar nuevamente `scripts/audit_exegesis_coverage.py` en el HEAD vigente de la rama y conservar el nuevo artefacto, SHA y número de ejecución.
2. Reconciliar las 96 entradas actuales con el inventario nuevo, verificando cobertura por versículos, no por coincidencia de capítulo.
3. Delimitar perícopas según el contexto literario; registrar libro, capítulo, versículos exactos, género, estructura y contexto anterior/posterior.
4. Resolver primero equivalencias y rangos superpuestos. Una misma unidad normalizada debe tener una sola ficha exegética.
5. Auditar los 237 casos parciales del snapshot antes de ampliar comentarios; después abordar los pendientes íntegros de mayor frecuencia y dispersión entre fuentes.
6. Para cada futura ficha, exigir una pregunta exegética definida, análisis textual contextual y fuentes académicas verificables. La frecuencia no decide la interpretación.
7. Mantener intactos los 150 estudios, los 100 documentos de Defensa, las citas bíblicas originales y el alcance doctrinal. Los comentarios son material complementario, no sustitución de las fuentes.
8. Validar referencias, ausencia de claves duplicadas por equivalencia, cobertura íntegra del alcance declarado y conservación de todas las referencias de origen.

## 9. Fuentes técnicas

- Artefacto: `exegesis-coverage-report.json`, dentro de `exegesis-coverage-864`.
- Auditor: `scripts/audit_exegesis_coverage.py`.
- Pruebas: `scripts/test_audit_exegesis_coverage.py`.
- Corpus: `assets/exegesis/passage_commentaries.json`.
- Estudios: `lib/study_data.dart`.
- Defensa: `assets/defensa_doctrinal/` e índice `assets/defensa_doctrinal/indice.json`.

**Limitación:** este documento prioriza y documenta los casos de mayor recurrencia del artefacto #864, pero no declara una lista exhaustiva y vigente de los 4.278 intervalos pendientes, porque el corpus y el auditor cambiaron después de esa ejecución. La lista completa debe regenerarse desde el HEAD actual antes de comenzar la redacción. No se redactaron comentarios exegéticos ni se modificaron los archivos de contenido.


---

# Auditoría vigente — workflow #1100 (15 de diciembre de 2026)

**HEAD auditado:** `eb73c69c1ec9b384c40d6ccc391e0e99a3e3d334` (rama `fix/comentarios-exegesis-contextual`, PR #133).  
**Ejecución:** [workflow #1100](https://github.com/Darvispolanco/la-sana-doctrina/actions/runs/49650312257), run ID `49650312257`.  
**Artefacto:** `exegesis-coverage-1100`, artifact ID `16931536683`, asociado exactamente al HEAD auditado.

## Resultado de CI

El job `Compile Flutter APK` terminó en **success**. En este run pasaron la validación de scripts Python, pruebas del parser de referencias y de cadenas Dart, auditoría editorial estricta, validación bíblica RV1909, auditoría de cobertura exegética, exportación/subida del inventario, validación del catálogo, análisis Flutter y pruebas. Los pasos de publicación APK/AAB y de release completo quedaron **skipped**; el parche Shorebird se ejecutó según el flujo configurado. Este registro no afirma que se haya publicado APK/AAB.

## Métricas exactas de #1100

| Métrica | Valor |
|---|---:|
| Archivos fuente | 111 |
| Ocurrencias de citas | 19.953 |
| Formas de referencia únicas | 5.362 |
| Intervalos únicos normalizados | 5.283 |
| Intervalos cubiertos íntegramente | 4.349 |
| Intervalos pendientes | 934 |
| Parciales (subconjunto de pendientes) | 108 |
| Versículos atómicos únicos | 14.288 |
| Versículos atómicos cubiertos | 8.071 |
| Versículos atómicos pendientes | 6.217 |
| Comentarios curados | 592 |
| Formas cubiertas / pendientes | 4.415 / 947 |
| Referencias extraídas inválidas | 0 |
| Scopes del corpus inválidos | 0 |

Cobertura por intervalos: **82,32 %** (4.349/5.283). Las 108 referencias parcialmente cubiertas ya están incluidas en los 934 intervalos pendientes; no deben sumarse otra vez.

## Reinicio obligatorio de la selección literaria

El artefacto #1100 reemplaza #1099 como fuente para el trabajo siguiente. La selección anterior no se puede reutilizar sin recalcular: cambió el conjunto de `missing[]` y su orden. Los primeros elementos de la nueva cola incluyen, entre otros, Job 1–2; Job 12:13; Job 29–31; Job 4–27; Josué 13:22; Josué 21:45; Juan 3:13; Juan 7:16–18; Juan 9; Jueces 6:34; Lamentaciones 3:1; Levítico 10:1–3; Lucas 14:12–14; Lucas 17:20–21; Marcos 10:18; Marcos 10:35–45; Marcos 12:1; Marcos 14:61–62; Marcos 15:33–34; Marcos 2:1–12; Mateo 15:18–19; Mateo 25; Mateo 25:14–30; Mateo 27:45–46; Mateo 27:45–50; Mateo 2:1–6; Mateo 8:23–27; Miqueas 3:1–12; Números 31:8; Números 3:5–10; y Proverbios 10:1.

**No se certifican 100 unidades literarias con el mero recuento de 112 intervalos.** Hay candidatos amplios que exigen segmentación por escenas, discursos, poemas u oráculos (por ejemplo, Job 1–2, Job 4–27, Job 29–31, Juan 9, 1 Reyes 16–21, 2 Reyes 9, Salmos 42–43, Deuteronomio 28 y Éxodo 12–14); también hay solapamientos que deben fusionarse solo cuando coinciden en una misma unidad literaria. Los versículos aislados se deben ampliar al párrafo o unidad que les da sentido. Para cada unidad final se registrarán rango, género, justificación contextual, referencias de `missing[]` cubiertas y número de fuentes.

La siguiente tarea es reconstruir y clasificar candidato por candidato desde el JSON completo del artefacto #1100, y ampliar la cola en su orden de prioridad hasta superar 100 unidades literarias reales. Hasta entonces **no se redactará un nuevo lote de comentarios**. Los 592 comentarios existentes no equivalen a 592 unidades faltantes ni a cobertura total.

No se modificaron Estudios, Defensa, Evaluaciones ni Diccionario. No se fusionó PR #133.


---

# Continuidad por estudio — 17 de diciembre de 2026

- Rama: `fix/comentarios-exegesis-contextual`; PR #133 abierta y sin fusionar.
- HEAD de partida: `b6a20efd3c9c8f922ab8cb3aea8552ab06979a1e`.
- Se inspeccionaron los estudios 60–68 de `lib/study_data.dart` sin modificar el archivo fuente.
- El corpus en el HEAD de partida contiene 1.077 comentarios.
- El cotejo preliminar por rangos explícitos no encontró referencias descubiertas en los estudios 60–67; algunas referencias con cadenas abreviadas o citas múltiples quedaron sin parseo concluyente. Por tanto, no se declaran esos estudios terminados hasta ejecutar la auditoría estricta completa.
- En el Estudio 68 («La paz de Dios») se detectaron seis referencias no cubiertas por las fichas existentes en el cotejo preliminar: Isaías 32:17; Zacarías 8:16-19; Ezequiel 37:26; Isaías 26:3-4; Salmos 4:8 y Salmos 37:37. Se delimitaron unidades literarias para evitar fichas de versículos aislados: Isaías 32:15-20; Zacarías 8:14-19; Ezequiel 37:24-28; Isaías 26:1-6; Salmos 4:1-8; Salmos 37:34-40.
- Se preparó un lote de seis comentarios con los nueve encabezados canónicos y bibliografía identificable (Blenkinsopp, Oswalt, Meyers, Boda, Block, Greenberg, Craigie y Goldingay). La escritura de `passage_commentaries.json` no se confirmó: la operación de actualización terminó con error de conexión y una lectura posterior verificó que el archivo seguía sin cambios (1.077 entradas). No se debe considerar incorporado el lote.
- Estado editorial del Estudio 68: **PENDIENTE / BLOQUEADO POR ESCRITURA NO CONFIRMADA**.
- CI y publicación: no se ejecutaron para este intento; no existe commit de comentarios ni evidencia de publicación Shorebird.
- Siguiente paso: reintentar la escritura del corpus mediante una operación Git de tamaño compatible; después validar JSON, nueve secciones, claves únicas, alcances, citas RV1909 y pruebas. Continuar el orden de estudios hasta el 150; no marcar ningún estudio como terminado sin auditoría completa y publicación confirmada.


---

# Continuidad — intento de escritura del Estudio 68 (17 de diciembre de 2026)

- Rama: `fix/comentarios-exegesis-contextual`; PR #133 abierta y sin fusionar.
- HEAD confirmado antes del intento: `9999f5f15e90d3a51a0739715043a6e272807906`.
- Se volvió a leer `assets/exegesis/passage_commentaries.json`: 1.077 comentarios. Se comprobó que no existen claves para las seis unidades propuestas del Estudio 68: Isaías 32:15-20; Zacarías 8:14-19; Ezequiel 37:24-28; Isaías 26:1-6; Salmos 4:1-8; Salmos 37:34-40.
- Se preparó una propuesta de seis fichas con los nueve apartados canónicos y bibliografía identificable. La operación de creación del blob del corpus completo falló con el error de transporte `h2 protocol error: error reading a body from connection`; no se recibió SHA de blob, no se creó árbol ni commit, y no se movió la referencia de la rama. Por tanto, las fichas no están incorporadas.
- No se ejecutó CI ni Shorebird para este intento. No existe evidencia de publicación nueva.
- Estado del Estudio 68: **PENDIENTE / BLOQUEADO POR FALLO DE TRANSPORTE AL ESCRIBIR EL CORPUS**.
- Siguiente paso: usar un mecanismo de actualización Git que soporte el tamaño completo del JSON (aprox. 4 MB) o realizar una modificación segmentada que preserve el archivo íntegro; después volver a leerlo y verificar las seis claves, nueve apartados, unicidad, referencias RV1909 y pruebas del proyecto. Solo después ejecutar CI y verificar si el flujo publica un parche.
- No se modificaron archivos fuente de Estudios ni Defensa. No se fusionó la PR ni se publicó APK/AAB.


## Continuidad — segundo intento de incorporación del Estudio 68 (17 de diciembre de 2026)

- Se releyó el estudio 68 en `lib/study_data.dart`: título «La paz de Dios: su perfecta armonía, plenitud y obra reconciliadora en Jesucristo».
- Se reconstruyeron seis comentarios de contexto completo, cada uno con los nueve apartados del esquema editorial: Isaías 32:15-20; Zacarías 8:14-19; Ezequiel 37:24-28; Isaías 26:1-6; Salmos 4:1-8; Salmos 37:34-40. La comprobación local confirmó que las seis claves faltaban y que cada propuesta contenía nueve apartados.
- El corpus se serializó íntegramente con 1.083 entradas y 4.608.309 caracteres. La escritura mediante la API de contenidos (`update_file`) volvió a fallar antes de devolver SHA o commit: `h2 protocol error: error reading a body from connection`. No se incorporó ninguna de las seis fichas; no se debe confundir la preparación local con una modificación del repositorio.
- El workflow asociado al commit de seguimiento anterior terminó con conclusión `skipped`; no constituye aprobación de pruebas. No se ejecutó Shorebird ni se publicó APK/AAB.
- Estado del Estudio 68: **PENDIENTE / BLOQUEADO POR LÍMITE DE TRANSPORTE DEL CONECTOR PARA EL JSON COMPLETO**. La próxima operación debe usar un canal de escritura que admita el tamaño del archivo o una operación Git de actualización por fragmentos/patch; no repetir el mismo envío de 4,6 MB. Mantener el orden y no avanzar al Estudio 69 hasta que las seis fichas estén guardadas y validadas.


---

# Continuidad por estudio — Estudio 68 integrado en addendum (18 de diciembre de 2026)

- Se incorporaron seis unidades literarias pendientes del Estudio 68: Isaías 32:15-20; Zacarías 8:14-19; Ezequiel 37:24-28; Isaías 26:1-6; Salmos 4:1-8; Salmos 37:34-40.
- Cada ficha contiene nueve apartados exegéticos, referencias relacionadas y bibliografía identificable.
- Para evitar reescribir el corpus maestro de aproximadamente 4,6 MB —operación que falló por límite de transporte— se creó `assets/exegesis/study_068_addendum.json` y se integró su carga con el corpus principal.
- Se habilitó la ruta incremental `exegesis/study_068_addendum.json` en ContentUpdateService y en `scripts/publish_content.py`.
- Se añadieron pruebas para las seis fichas y para resolver las referencias del Estudio 68 contra el corpus fusionado.
- Se ajustó el workflow para ejecutar análisis y pruebas en cada push de esta rama sin disparar automáticamente un parche Shorebird.
- Estado: **contenido incorporado; pendiente resultado de CI**. No se declara publicado ningún parche ni APK/AAB.


---

# Continuidad — Estudio 101, literatura sapiencial (18 de diciembre de 2026)

- HEAD auditado antes del cambio: `b6718c54f694ac7744661911b2825945d3864339`; rama `fix/comentarios-exegesis-contextual`, PR #133 abierta.
- Se inspeccionó el Estudio 101 («La literatura sapiencial: sabiduría, temor de Dios y vida cotidiana») en `lib/study_data.dart`. No se modificó el archivo fuente.
- La revisión de los scopes existentes confirmó cobertura de Salmos 1, Job 1–3, Job 28 y partes de Job 38–42, además de varios pasajes de Proverbios y Eclesiastés. No se puede considerar cubierto el rango completo Job 4–27: las fichas existentes son fragmentarias y no cubren la secuencia entera. Ese rango exige segmentación por discursos y respuestas; no se debe crear una ficha artificial que abarque todo el diálogo.
- Se preparó `assets/exegesis/study_101_addendum.json` con tres unidades delimitadas: Salmos 37:1-40 (salmo sapiencial completo), Job 29:1–31:40 (defensa final de Job) y Job 32:1–37:24 (discursos de Eliú). Cada ficha contiene exactamente los nueve apartados canónicos, referencias relacionadas y bibliografía verificable.
- Bibliografía contrastada: Clines, *Job 21–37* (WBC 18A, 2006; registro editorial y bibliotecario); Newsom, *The Book of Job: A Contest of Moral Imaginations* (Oxford University Press, 2003); Craigie, *Psalms 1–50* (WBC 19, 1983); Goldingay, *Psalms, Volume 1: Psalms 1–41* (Baker Academic, 2006).
- Se integró el addendum en la lista de recursos permitidos y fallback de `ContentUpdateService`, en el publicador de contenido y en el auditor de cobertura. Se añadió una prueba estructural de las tres fichas.
- Estado editorial del Estudio 101: **PENDIENTE**. Los tres pasajes añadidos no resuelven el rango Job 4–27 ni certifican la cobertura de todas las referencias del estudio. Próximo paso: reconstruir el inventario de Job 4–27 desde el auditor, dividirlo por intervenciones y verificar cada unidad contra RV1909 antes de redactar el siguiente lote.
- No se modificaron los archivos fuente de Estudios ni Defensa. No se publica ni se declara publicado un parche Shorebird o APK/AAB en este registro.


## Continuidad — Estudio 101, cierre del diálogo de Job (18 de diciembre de 2026)

- Se inspeccionó el Estudio 101 en `lib/study_data.dart`: contiene una sección que cita Job 4–27; no se modificó el archivo fuente.
- Se completó la cobertura exegética de ese intervalo en `assets/exegesis/study_101_addendum.json` con tres unidades literarias no solapadas: Job 4:1–14:22 (primer ciclo dialogal), Job 15:1–21:34 (segundo ciclo) y Job 22:1–27:23 (tercer ciclo, cuya asimetría textual se conserva).
- Cada unidad incluye los nueve apartados editoriales, referencias relacionadas y bibliografía identificable de Clines, Habel, Newsom y Hartley. Las voces de los amigos se atribuyen a sus personajes y no se presentan automáticamente como la conclusión narrativa del libro.
- Se amplió `test/exegesis_corpus_test.dart` para exigir las tres claves adicionales y validar estructura, extensión de secciones y bibliografía.
- La carga remota, el fallback local, el publicador y el auditor ya reconocían `study_101_addendum.json`; no fue necesario modificar código de la aplicación ni archivos fuente de Estudios o Defensa.
- Estado: **CONTENIDO EXEGÉTICO COMPLETADO; PUBLICACIÓN PENDIENTE**. El commit que integra el contenido es `4819c8029634371366b16924855b84035253529f`; se requiere CI exitoso y confirmación del paso Shorebird antes de cerrar editorialmente el Estudio 101.
- No se fusionó el PR ni se generó APK/AAB.
