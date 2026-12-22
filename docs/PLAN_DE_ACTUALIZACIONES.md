# Plan de actualizaciones y criterios de desarrollo — La Sana Doctrina

> Documento de referencia obligatorio para planificar, implementar, revisar y publicar cambios en La Sana Doctrina.

**Repositorio:** `Darvispolanco/la-sana-doctrina`  
**Versión base documentada en README:** `0.1.4+917`  
**Estado del plan:** hoja de ruta; las versiones futuras son orientativas y no implican que sus funciones ya estén implementadas.

## 1. Regla obligatoria antes de cada cambio

Antes de modificar código, contenido, recursos, configuración, documentación o flujos de GitHub Actions:

1. Leer este documento y localizar la fase y versión activa.
2. Revisar el estado real del repositorio: rama, versión, PR abiertos, cambios recientes, archivos afectados y pruebas existentes.
3. Clasificar el cambio como:
   - corrección necesaria para la versión activa;
   - trabajo ya aprobado para esa versión;
   - función prevista para una versión futura;
   - mejora no contemplada o que requiere evaluación.
4. Confirmar que el cambio pertenece a la versión en curso y que no contradice sus objetivos.
5. Comprobar dependencias, compatibilidad, duplicados, conflictos y posibles regresiones.
6. Implementar únicamente el alcance que corresponda. No adelantar funciones de versiones posteriores dentro de la versión activa.
7. Actualizar este documento cuando cambie la prioridad, el alcance, el estado o la versión objetivo.
8. Ejecutar las validaciones pertinentes y registrar qué se modificó y qué quedó pendiente.

**Si una solicitud no corresponde a la versión activa, registrarla en la versión futura adecuada; no incorporarla por conveniencia.** Si se trata de una corrección crítica de seguridad, pérdida de datos o fallo grave, atenderla de inmediato y documentar la excepción.

## 2. Prioridad de trabajo actual

### Versión 0.1.4 — consolidación, corrección y estabilización

La prioridad inmediata acordada es terminar la revisión y consolidación de los cambios destinados a la línea 0.1.4 antes de abrir el desarrollo funcional de 0.1.5.

Lista de trabajo:

- Auditar los PR pendientes relacionados con la consolidación (se mencionaron 17; verificar en GitHub cuántos continúan abiertos).
- Comparar cada cambio con los archivos originales y con el estado actual de la rama destino.
- Detectar conflictos, implementaciones repetidas, archivos obsoletos y cambios incompatibles.
- Conservar los cambios válidos y eliminar o descartar únicamente lo que esté duplicado, roto o contradiga el comportamiento esperado.
- Integrar en una sola línea de trabajo los cambios compatibles destinados a 0.1.4.
- Revisar contenido bíblico, referencias, comentarios exegéticos, Estudios, Defensa, Evaluaciones y Diccionario cuando estén dentro del alcance de los cambios.
- Ejecutar análisis estático, pruebas automatizadas, validaciones de contenido y compilación Android cuando el entorno lo permita.
- Revisar GitHub Actions y comprobar si el cambio requiere parche Shorebird o APK completa.
- No cambiar el identificador del paquete ni la clave de firma de distribución.
- No declarar finalizada la consolidación ni publicar un artefacto hasta verificar los resultados.

**Criterio de salida:** cambios previstos para 0.1.4 revisados, sin duplicaciones conocidas ni conflictos pendientes; pruebas relevantes ejecutadas y resultado de compilación/publicación comprobado. No asumir que un PR está integrado solo porque exista o esté aprobado.

## 3. Hoja de ruta futura

Las versiones siguientes son una planificación tentativa. Antes de iniciar cada una, comprobar el estado real de la versión anterior y ajustar el alcance sin perder los objetivos aprobados.

### 0.1.5 — navegación y consulta bíblica
- Referencias bíblicas cruzadas.
- Búsqueda global mejorada.
- Historial de búsquedas y pasajes consultados.

### 0.1.6 — contexto bíblico
- Cronología bíblica interactiva.
- Atlas y mapas de lugares bíblicos.
- Fichas de personajes.
- Contexto histórico, geográfico y cultural.

### 0.1.7 — biblioteca teológica
- Historia de la Iglesia y de las doctrinas.
- Teología sistemática y hermenéutica.
- Apologética ampliada.
- Comparación de interpretaciones doctrinales.
- Evidencias históricas, arqueológicas y transmisión textual.

### 0.1.8 — investigación avanzada
- Investigación temática con fuentes verificables.
- Comparación de posiciones y pasajes relacionados.
- Informes con bibliografía, incluyendo formato APA 7 cuando corresponda.
- Separación explícita entre evidencia, interpretación y conclusión.

### 0.1.9 — formación
- Cursos organizados por niveles.
- Planes de lectura.
- Evaluaciones y exámenes temáticos.
- Tarjetas de memorización y seguimiento del progreso.

### 0.2.0 — asistente bíblico inteligente
- Consultas sobre pasajes y temas doctrinales.
- Explicaciones contextuales y referencias cruzadas.
- Investigación en Internet cuando sea necesaria.
- Contraste de fuentes y señalamiento de incertidumbre.
- Funcionamiento sin conexión para los recursos que puedan estar disponibles localmente.

### Etapa posterior — traducción bíblica propia al español
Proyecto independiente, con su propio ciclo de investigación, revisión y validación:

- Traducir al español desde testimonios antiguos en hebreo, arameo y griego.
- Aplicar equivalencia formal: conservar las expresiones y estructura del original en la medida compatible con el significado y la gramática del español.
- Estudiar crítica textual, variantes, gramática, vocabulario y contexto.
- Documentar las decisiones y lecturas alternativas.
- No insertar interpretaciones doctrinales en el texto traducido.
- Mantener intactas RVR1960, RV1909 y las demás traducciones existentes.
- No usar Google Translate ni otra traducción automática como autoridad textual.
- Usar herramientas automáticas solo como apoyo secundario, con revisión especializada.
- Respetar licencias de ediciones críticas, bases de datos y recursos utilizados.
- Comenzar con un proyecto piloto —se propuso el Evangelio de Juan— y ampliar solo después de validar el método.

### Etapa posterior — traductor multilingüe independiente
- Diseñar un servicio de traducción general separado del módulo de traducción bíblica.
- Incorporar progresivamente idiomas compatibles.
- Traducir entre español y otros idiomas, y entre otros idiomas cuando el motor lo permita.
- Conservar contexto y terminología especializada.
- Comparar original y traducción y señalar ambigüedades.
- No modificar automáticamente el texto de la traducción bíblica propia.

## 4. Mejoras complementarias previstas

Incorporar cuando se prioricen y se asignen a una versión concreta:

- Cuaderno personal: notas, resaltados, carpetas y preguntas pendientes.
- Exportación de notas y estudios a PDF.
- Respaldo y restauración de datos personales.
- Mejoras de lectura en voz alta, resaltado sincronizado y desplazamiento automático.
- Accesibilidad y ajustes de tamaño de texto.
- Optimización de almacenamiento, rendimiento y uso sin conexión.
- Mejoras de navegación y elementos guardados.
- Herramientas para preparar bosquejos, clases y materiales de enseñanza.

## 5. Reglas de calidad y alcance

- GitHub es la fuente de verdad del código y de este plan.
- No inventar archivos, funciones, contenido bíblico, fuentes, resultados de pruebas ni estados de PR.
- No reemplazar contenido original sin comparar y justificar el cambio.
- Evitar duplicar funciones, estudios, comentarios, referencias y recursos.
- Mantener separados el texto bíblico, las notas, la interpretación y la postura doctrinal.
- Las afirmaciones históricas, lingüísticas y académicas deben apoyarse en fuentes verificables.
- Mantener la aplicación en español en la etapa actual; otros idiomas de interfaz son una decisión independiente.
- Priorizar compatibilidad, funcionamiento sin conexión, rendimiento en dispositivos modestos y protección de datos locales.
- No aumentar la versión ni el número de compilación por cambios documentales o internos que no constituyan una publicación.
- Los parches Shorebird solo se usarán para cambios compatibles con la base instalada. Cambios nativos, plugins nativos, permisos o recursos que exijan empaquetado requieren evaluar una APK completa.
- Conservar el mismo applicationId y la firma de distribución para permitir actualizaciones compatibles.
- Toda nueva función debe tener criterios de aceptación y pruebas apropiadas antes de considerarse terminada.

## 6. Registro de cambios de este plan

Actualizar esta sección cada vez que se cambie la prioridad o el alcance:

| Fecha | Cambio | Motivo |
|---|---|---|
| 2026-12-22 | Creación del plan y regla de consulta obligatoria | Centralizar criterios y evitar mezclar funciones de distintas versiones |

---

**Instrucción para futuras sesiones y colaboradores:** antes de comenzar cualquier tarea en este repositorio, consultar `docs/PLAN_DE_ACTUALIZACIONES.md`. La prioridad vigente de este documento prevalece como guía de planificación, pero siempre debe contrastarse con el estado real del repositorio y las instrucciones más recientes del proyecto.
