# Auditoría de continuidad — Estudio 103 (Proverbios)

**Fecha de revisión:** 18 de diciembre de 2026  
**Repositorio:** `Darvispolanco/la-sana-doctrina`  
**PR:** #133 — `fix/comentarios-exegesis-contextual`  
**HEAD auditado:** `6f2b56b15e9f3324ca108cdf9256ca4cb4e12dce`  
**Workflow:** #1626 — run `50401679227`  
**Artefacto:** `exegesis-coverage-1626`, ID `17272014339`

## 1. Estado comprobado

El catálogo contiene el Estudio 101, «La literatura sapiencial: sabiduría, temor de Dios y vida cotidiana», seguido del Estudio 102, «El libro de Job: sufrimiento, justicia y soberanía de Dios», y del Estudio 103, «Proverbios: sabiduría práctica para una vida que honra a Dios». Por tanto, el siguiente estudio numerado después del bloque de Job es el 103.

El workflow #1626 terminó correctamente. Pasaron el gate editorial estricto, la validación de referencias bíblicas RV1909, la auditoría exegética, la validación del catálogo, el análisis Flutter y las pruebas. Los pasos de publicación APK/AAB y Shorebird quedaron omitidos; este trabajo no declara ninguna publicación.

## 2. Inventario exegético vigente

Valores leídos directamente de `exegesis-coverage-report.json` del artefacto #1626:

| Métrica | Valor |
|---|---:|
| Archivos fuente | 111 |
| Ocurrencias de citas | 18.693 |
| Formas de referencia únicas | 4.914 |
| Intervalos únicos | 4.836 |
| Intervalos cubiertos | 4.561 |
| Intervalos pendientes | 275 |
| Intervalos parciales (subconjunto de pendientes) | 115 |
| Versículos atómicos únicos | 14.152 |
| Versículos atómicos cubiertos | 11.605 |
| Versículos atómicos pendientes | 2.547 |
| Comentarios curados | 1.301 |
| Formas cubiertas / pendientes | 4.635 / 279 |
| Referencias extraídas inválidas | 0 |
| Ámbitos curatoriales inválidos | 3 |

Cobertura de intervalos: **94,31 %** (4.561 / 4.836). Los 115 intervalos parciales están incluidos dentro de los 275 pendientes; no se suman por separado.

El informe señala tres ámbitos curatoriales inválidos: dos incidencias asociadas a `Jonás 1:17-2:10` (campo `key` y campo `scope`) y una asociada a la forma compuesta `Salmos 89:3-4,19-37` (campo `key`). No se corrigen aquí porque requieren ajustar y validar el esquema de alcance, no solo cambiar texto.

## 3. Referencias del Estudio 103 que siguen pendientes

Se compararon las referencias declaradas por las diez secciones del Estudio 103 con el `missing[]` vigente. Cinco intervalos del estudio aparecen pendientes en el artefacto:

| Referencia | Ocurrencias | Fuentes | Delimitación literaria para revisión |
|---|---:|---:|---|
| Proverbios 10:1 | 1 | 1 | Dicho sapiencial antitético completo; comprobar que el versículo funciona como proverbio autónomo y no ampliar por mera continuidad de capítulo. |
| Proverbios 25:1 | 1 | 1 | Encabezamiento editorial de la colección atribuida a los varones de Ezequías; revisar junto con 25:1-5 para distinguir título y primeros dichos. |
| Proverbios 6:20-23 | 1 | 1 | Instrucción paternal continua sobre guardar el mandamiento; unidad exhortativa coherente. |
| Proverbios 6:6-11 | 1 | 1 | Exhortación sobre la hormiga y la diligencia; imagen y aplicación forman un solo dicho ampliado. |
| Proverbios 30:7-9 | 1 | 1 | Oración de Agur con dos peticiones y su justificación; unidad poética breve completa. |

Las otras referencias del Estudio 103 consultadas no aparecen en `missing[]` como intervalos exactos pendientes en este artefacto. Esto no autoriza a inferir cobertura de cualquier rango mayor o menor: la auditoría posterior debe comprobar los intervalos normalizados y los versículos atómicos correspondientes.

## 4. Decisión editorial

- El Estudio 103 está presente y contiene diez secciones desarrolladas.
- Los cinco intervalos anteriores quedan registrados como candidatos prioritarios vinculados explícitamente al Estudio 103.
- No se añadió ningún comentario exegético en este cambio.
- No se modificaron `lib/study_data.dart`, Defensa, Evaluaciones ni Diccionario.
- No se declara certificada la selección de cien unidades literarias. La cola actual de 275 intervalos debe reconstruirse desde el artefacto #1626 y clasificarse por unidad literaria real antes de iniciar otro lote, conforme a la regla editorial vigente.

## 5. Próximo paso verificable

Completar la auditoría contextual de los cinco pasajes de Proverbios, cotejar cada límite con el texto RV1909 y con el inventario atómico, y mantenerlos en espera hasta que la selección global alcance cien unidades literarias confirmadas. Después, redactar únicamente los comentarios que sigan pendientes, evitando duplicar entradas ya existentes.
