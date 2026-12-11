# Estándar de calidad editorial y doctrinal

## Propósito

Este estándar convierte la revisión de Estudios, Defensa, Evaluaciones y Diccionario en un proceso verificable. Las pruebas automáticas comprueban integridad y detectan señales; no sustituyen la exégesis, la investigación histórica ni la revisión doctrinal.

## 1. Estudios bíblicos

Cada estudio debe:
- Formular un tema y un objetivo que no sean simples repeticiones del título.
- Delimitar el pasaje y explicar su contexto literario, histórico y canónico.
- Distinguir observación textual, interpretación, síntesis doctrinal y aplicación.
- Explicar por qué las referencias citadas respaldan cada afirmación; evitar cadenas de citas sin argumento.
- Tratar los textos difíciles en su contexto y reconocer interpretaciones alternativas relevantes.
- Evitar repetir una sección ya desarrollada en otro estudio. Cuando el mismo pasaje reaparezca, indicar qué pregunta distinta se está respondiendo.
- Concluir a partir del desarrollo, sin introducir afirmaciones nuevas.

## 2. Defensa doctrinal

Cada documento debe:
- Identificar con precisión la afirmación o postura que evalúa.
- Representar la posición examinada de forma fiel, con fuentes primarias u oficiales cuando existan; no atribuir una creencia a todos los miembros de un grupo.
- Separar datos históricos comprobables, afirmaciones de la fuente estudiada e interpretación teológica.
- Sustentar fechas, autores, movimientos y acontecimientos con bibliografía identificable: autor o institución, título, editorial o publicación, año y página/sección cuando sea posible.
- Exponer el contexto de los pasajes bíblicos y reconocer límites de inferencia gramatical o léxica.
- Presentar una respuesta trinitaria coherente con el monoteísmo bíblico: un solo Dios, Padre, Hijo y Espíritu Santo; sin confundir las personas ni dividir la esencia divina.
- Mantener numeración consecutiva, encabezados claros y una sección final de referencias.
- Evitar caricaturizar, ridiculizar o atribuir intenciones a quienes sostienen otra postura.

## 3. Evaluaciones

Cada pregunta debe:
- Evaluar un conocimiento identificable, no la memorización de una frase aislada.
- Tener una sola respuesta inequívocamente correcta según el contenido bíblico y doctrinal enseñado.
- Incluir distractores plausibles, paralelos en longitud y sin pistas gramaticales obvias.
- Citar el pasaje que permite comprobar la respuesta.
- Explicar por qué la respuesta es correcta y, cuando el reactivo lo requiera, por qué las alternativas confunden conceptos.
- Evitar duplicar preguntas con redacción diferente pero mismo objetivo cognitivo.
- Distribuir las posiciones correctas sin patrones previsibles.
- Ser revisada por un segundo control doctrinal antes de incorporarse.

## 4. Diccionario

Cada entrada debe:
- Definir el término de forma precisa y distinguirlo de conceptos cercanos.
- Incluir contexto de uso dentro de la Biblia o del material formativo.
- Aportar referencias pertinentes y explicar el vínculo entre ellas y la definición.
- Usar términos hebreos o griegos solo cuando la forma, transliteración y significado estén comprobados.
- Mantener una categoría temática normalizada.
- Evitar definiciones circulares, vocabulario ambiguo y afirmaciones confesionales presentadas como si fueran la definición léxica del término.

## 5. Fuentes y citas

- La RVR1960 es la traducción de referencia principal para el contenido formativo; cuando se consulte la RV1909 integrada en la app, identificar la traducción y no mezclar versificaciones sin advertencia.
- Las afirmaciones sobre el sentido del texto deben apoyarse primero en el pasaje y su contexto.
- Las afirmaciones históricas requieren fuentes históricas; una lista de referencias bíblicas no las documenta.
- Las afirmaciones sobre griego o hebreo deben identificar la forma examinada y usar léxicos/gramáticas reconocibles. No presentar una glosa de diccionario como conclusión exegética.
- Registrar bibliografía completa y verificable; no inventar títulos, autores, páginas, DOI ni citas textuales.
- Diferenciar fuente primaria, fuente académica secundaria y recurso de consulta.

## 6. Gravedad de hallazgos

- **Crítica:** error bíblico/doctrinal, cita inexistente o usada en sentido contrario, dato histórico falso, respuesta incorrecta marcada como correcta.
- **Alta:** inferencia no demostrada, postura contraria mal representada, fuente no verificable para una afirmación histórica, pregunta ambigua o más de una respuesta defendible.
- **Media:** repetición sustantiva, contexto insuficiente, explicación débil, referencias excesivas o poco pertinentes.
- **Baja:** numeración, estilo, formato, redundancia menor o inconsistencia de categoría.

## 7. Flujo de aprobación

1. Registrar el hallazgo con módulo, ID, ubicación, evidencia y gravedad.
2. Proponer una corrección mínima que conserve la intención doctrinal válida.
3. Contrastar pasaje completo y fuentes externas verificables.
4. Revisar la corrección por una segunda lectura independiente.
5. Ejecutar pruebas automatizadas y comparar el contenido antes/después.
6. No marcar como resuelto un hallazgo semántico solo porque pasa una prueba de longitud o formato.

## 8. Alcance de la automatización

`scripts/audit_content_quality.py` genera indicadores de estructura, numeración, redundancia potencial y contexto. Sus alertas son una cola de revisión, no veredictos sobre la verdad de una interpretación. La aprobación final de exégesis, historia, doctrina y respuestas de evaluación sigue requiriendo revisión humana.
