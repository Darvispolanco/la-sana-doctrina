# Selección literaria inicial — inventario #1004

**Base reproducible:** PR #133, rama `fix/comentarios-exegesis-contextual`, HEAD `d59a6e217673c848452eb44024de1b9070d3f12d`; workflow #1004, run `48719829937`; artefacto `exegesis-coverage-1004`, ID `16489544099`.

Este documento registra la primera revisión contextual de los 112 primeros elementos de `missing[]`. No modifica los módulos fuente. No autoriza todavía la redacción de comentarios: los límites propuestos deben contrastarse con el texto bíblico completo RV1909 y el contexto literario inmediato antes de marcar una unidad como definitivamente certificada.

## 1. Resultado del inventario actual

- 111 archivos fuente; 19.960 ocurrencias.
- 5.283 intervalos únicos: 4.033 cubiertos y 1.250 pendientes.
- 113 intervalos parciales, incluidos dentro de los 1.250 pendientes.
- 14.261 versículos atómicos: 6.754 cubiertos y 7.507 pendientes.
- 445 comentarios curados; 1.272 formas de referencia pendientes; 0 referencias extraídas inválidas.
- Cobertura de intervalos: 76,34 %.

La unidad de progreso sigue siendo el intervalo bíblico normalizado con cobertura completa/parcial/pendiente. Los 112 registros de abajo son una selección prioritaria, no el inventario total.

## 2. Decisiones de normalización y solapamiento

| Candidatos de missing[] | Decisión | Unidad literaria de trabajo | Justificación |
|---|---|---|---|
| 5 Hechos 17:16-34; 66 Hechos 17:16-31 | Fusionar | Hechos 17:16-34 | Ambos límites describen el discurso de Atenas; el rango más amplio conserva el cierre narrativo del episodio. |
| 124 Hechos 17 | Dividir | Hechos 17:1-15 y 17:16-34 | El capítulo contiene la misión en Tesalónica/Berea y, después, la escena ateniense; no es una sola escena. |
| 10 Lucas 4:1; 11 Lucas 4:1-13 | Fusionar y ampliar | Lucas 4:1-13 | Una sola narración de las tentaciones; el versículo inicial no constituye unidad independiente. |
| 17 Salmos 16:11; 95 Salmos 16:8-11 | Fusionar | Salmos 16:8-11 | El versículo 11 cierra la estrofa de confianza y esperanza. |
| 25 Deuteronomio 30:19; 58 Deuteronomio 30:19-20 | Fusionar y ampliar | Deuteronomio 30:15-20 | La elección entre vida y muerte concluye el llamamiento del pacto. |
| 27 Éxodo 33:18-23; 62 Éxodo 33:18-19 | Fusionar y ampliar | Éxodo 33:12-23 | Petición de Moisés, respuesta divina y proclamación de la gloria forman una escena continua. |
| 35 Isaías 11:1-10; 68 Isaías 11:1-2 | Fusionar | Isaías 11:1-10 | El vástago davídico, su investidura y el reino de paz pertenecen al mismo oráculo. |
| 128 Isaías 11:6-9 | Fusionar con el oráculo anterior | Isaías 11:1-10 | Es la sección de paz de la misma visión, no una unidad independiente. |
| 49 Salmos 19:7-11; 96 Salmos 19:7-9 | Fusionar | Salmos 19:7-11 | La sección sobre la instrucción de Jehová es una estrofa del salmo. |
| 50 Salmos 33:6-9; 99 Salmos 33:6 | Fusionar | Salmos 33:6-9 | La creación por la palabra de Jehová se desarrolla como una sola estrofa. |
| 64 Filipenses 3:12-14; 65 Filipenses 3:12-16 | Fusionar | Filipenses 3:12-16 | La metáfora de la carrera y el llamamiento a proseguir forman el mismo párrafo. |
| 74 Lamentaciones 3:19-26; 75 Lamentaciones 3:22-23 | Fusionar | Lamentaciones 3:19-26 | La memoria de la aflicción y la esperanza en la misericordia constituyen una estrofa. |
| 53 Santiago 3:13-18; 101 Santiago 3:17-18 | Fusionar | Santiago 3:13-18 | Contraste entre sabiduría terrenal y sabiduría de lo alto. |
| 19 2 Corintios 8:9; 55 2 Corintios 8-9 | No fusionar todo el bloque | 2 Corintios 8:1-15; 8:16-24; 9:1-15 | El versículo 9 pertenece al argumento de la generosidad de Cristo en el capítulo 8; los dos capítulos desarrollan argumentos y etapas distintas. |
| 78 Lucas 24; 79 Lucas 24:50-53 | Dividir | Lucas 24:1-12; 24:13-35; 24:36-49; 24:50-53 | Tumba, Emaús, apariciones y ascensión son escenas diferenciadas; 50-53 es solo el cierre. |

## 3. Bloques amplios que deben dividirse

| Candidato | Límites de trabajo propuestos | Tipo y razón |
|---|---|---|
| 30 Génesis 12 | 12:1-9; 12:10-20 | Llamamiento y salida de Abram; episodio de Abram en Egipto. |
| 31 Génesis 6-9 | 6:1-8; 6:9-22; 7:1-24; 8:1-22; 9:1-17 | Corrupción, preparación del arca, entrada/juicio, descenso de las aguas y pacto. |
| 45 Números 22-24 | 22:1-21; 22:22-35; 22:36-23:12; 23:13-26; 23:27-24:25 | Encargo a Balaam, encuentro con el ángel, y tres ciclos de oráculos. |
| 60 Éxodo 19-24 | 19:1-25; 20:1-21; 20:22-23:33; 24:1-18 | Teofanía, Decálogo, legislación del pacto y ratificación. |
| 61 Éxodo 28-29 | 28:1-43; 29:1-46 | Vestiduras sacerdotales y rito de consagración. |
| 39 Job 38-42 | 38:1-40:5; 40:6-41:34; 42:1-6; 42:7-17 | Primer discurso divino y respuesta inicial; segundo discurso; respuesta final de Job; epílogo. |
| 67 Hechos 19 | 19:1-10; 19:11-20; 19:21-41 | Enseñanza en Éfeso, señales y expansión, disturbio público. |
| 78 Lucas 24 | 24:1-12; 24:13-35; 24:36-49; 24:50-53 | Cuatro escenas pascuales diferenciadas. |
| 102 Tito 1 | 1:1-4; 1:5-9; 1:10-16 | Saludo; requisitos de ancianos; falsos maestros. |
| 55 2 Corintios 8-9 | 8:1-15; 8:16-24; 9:1-15 | Exhortación y ejemplo macedonio; delegados y rendición de cuentas; preparación y teología de la generosidad. |
| 110 Eclesiastés 2:1-26 | 2:1-11; 2:12-17; 2:18-26 | Experimento del placer; sabiduría y muerte; trabajo y legado. |
| 104 1 Reyes 22:1-28 | 22:1-14; 22:15-28 | Consejo y profetas; intervención y profecía de Micaías. |

## 4. Registro de los 112 intervalos prioritarios

La columna «fuentes» es el `source_count` exacto del artefacto. Los rangos de la columna «unidad propuesta» son límites de revisión contextual, no afirmación de que el comentario ya exista.

| # | Intervalo missing[] | Ocurr. | Fuentes | Decisión / unidad propuesta |
|---:|---|---:|---:|---|
| 1 | Números 31:16 | 9 | 3 | Ampliar: 31:13-24, episodio de juicio y purificación de los oficiales. |
| 2 | 2 Corintios 2:5-11 | 6 | 2 | Confirmar: 2:5-11, disciplina y restauración del ofensor. |
| 3 | Ezequiel 18:30-32 | 6 | 2 | Confirmar: 18:30-32, llamamiento profético al arrepentimiento. |
| 4 | Génesis 16:7-13 | 6 | 3 | Ajustar: 16:7-14, encuentro del mensajero de Jehová con Agar. |
| 5 | Hechos 17:16-34 | 6 | 2 | Fusionar con #66; ampliar hasta 17:34, discurso en el Areópago. |
| 6 | Hechos 1:21-26 | 6 | 3 | Confirmar: 1:21-26, elección de Matías. |
| 7 | Job 11:7-9 | 6 | 1 | Ampliar: 11:7-12, preguntas de Zofar sobre la sabiduría divina; discurso distinto de Job 42. |
| 8 | Job 42:2 | 6 | 1 | Ampliar: 42:1-6, respuesta final de Job; no fusionar con Job 11. |
| 9 | Lucas 18:9-14 | 6 | 2 | Confirmar: 18:9-14, parábola del fariseo y el publicano. |
| 10 | Lucas 4:1 | 6 | 2 | Fusionar con #11: 4:1-13, tentación de Jesús. |
| 11 | Lucas 4:1-13 | 6 | 2 | Unidad base de #10: 4:1-13. |
| 12 | Proverbios 3:5-6 | 6 | 1 | Ajustar: 3:1-12, exhortación paternal sobre confianza y dirección. |
| 13 | Proverbios 9:10 | 6 | 1 | Ajustar: 9:7-12, contraste sapiencial y temor de Jehová. |
| 14 | Salmos 100:5 | 6 | 1 | Ampliar: Salmo 100:1-5, himno completo de acción de gracias. |
| 15 | Salmos 102 | 6 | 4 | Confirmar: Salmo 102 completo, lamento individual. |
| 16 | Salmos 104 | 6 | 4 | Confirmar: Salmo 104 completo, himno de creación; distinto del Salmo 102. |
| 17 | Salmos 16:11 | 6 | 2 | Fusionar con #95: 16:8-11, estrofa final de confianza. |
| 18 | 1 Pedro 4:10-11 | 5 | 1 | Ajustar: 4:7-11, servicio mutuo y administración de dones. |
| 19 | 2 Corintios 8:9 | 5 | 3 | Incluir en 8:1-15, argumento sobre la gracia y generosidad de Cristo. |
| 20 | 2 Juan 7-11 | 5 | 3 | Confirmar: 7-11, advertencia contra engañadores y falsa doctrina de Cristo. |
| 21 | Apocalipsis 12:9 | 5 | 1 | Ajustar: 12:7-12, conflicto celestial y caída del acusador. |
| 22 | Daniel 12:1-3 | 5 | 2 | Ajustar: 12:1-4, liberación, resurrección y destino final. |
| 23 | Daniel 2:20-21 | 5 | 1 | Ajustar: 2:20-23, alabanza de Daniel por la sabiduría revelada. |
| 24 | Deuteronomio 19:15 | 5 | 2 | Ajustar: 19:15-21, testigos y justicia judicial. |
| 25 | Deuteronomio 30:19 | 5 | 2 | Fusionar con #58; ampliar: 30:15-20, elección de vida. |
| 26 | Éxodo 15:11 | 5 | 1 | Ampliar: 15:1-18, cántico de Moisés y Miriam. |
| 27 | Éxodo 33:18-23 | 5 | 3 | Fusionar con #62; ampliar: 33:12-23, intercesión y revelación de la gloria. |
| 28 | Ezequiel 13:1-16 | 5 | 1 | Confirmar: 13:1-16, oráculo contra profetas falsos. |
| 29 | Filipenses 1:21-23 | 5 | 1 | Ajustar: 1:19-26, vida, muerte y servicio apostólico. |
| 30 | Génesis 12 | 5 | 1 | Dividir: 12:1-9 y 12:10-20. |
| 31 | Génesis 6-9 | 5 | 1 | Dividir en cinco etapas: 6:1-8; 6:9-22; 7:1-24; 8:1-22; 9:1-17. |
| 32 | Hechos 18:24-28 | 5 | 3 | Confirmar: 18:24-28, ministerio de Apolos. |
| 33 | Hechos 24:15 | 5 | 2 | Ajustar: 24:10-21, defensa de Pablo y esperanza de resurrección. |
| 34 | Hechos 3:1 | 5 | 1 | Ampliar: 3:1-10, sanidad del hombre cojo; revisar también #126. |
| 35 | Isaías 11:1-10 | 5 | 1 | Fusionar con #68 y #128: 11:1-10, oráculo mesiánico y reino de paz. |
| 36 | Isaías 57:15 | 5 | 1 | Ajustar: 57:14-21, exaltación divina y consuelo del contrito. |
| 37 | Isaías 66:1-2 | 5 | 1 | Ajustar: 66:1-4, soberanía de Dios y humildad verdadera. |
| 38 | Isaías 7:14 | 5 | 2 | Ajustar: 7:10-17, señal dada a la casa de David. |
| 39 | Job 38-42 | 5 | 2 | Dividir: 38:1-40:5; 40:6-41:34; 42:1-6; 42:7-17. |
| 40 | Josué 24:15 | 5 | 1 | Ajustar: 24:14-28, renovación del pacto y compromiso de servir a Jehová. |
| 41 | Juan 18:36 | 5 | 1 | Ajustar: 18:33-38, diálogo de Jesús con Pilato sobre su reino. |
| 42 | Juan 7:53-8:11 | 5 | 2 | Conservar como unidad con nota crítica textual explícita sobre su transmisión manuscrita y ubicación variable. |
| 43 | Marcos 8:34-38 | 5 | 2 | Ajustar: 8:34-9:1, llamado al discipulado y anuncio del reino. |
| 44 | Mateo 14:33 | 5 | 2 | Ampliar: 14:22-33, Jesús camina sobre el mar y es reconocido por los discípulos. |
| 45 | Números 22-24 | 5 | 2 | Dividir: 22:1-21; 22:22-35; 22:36-23:12; 23:13-26; 23:27-24:25. |
| 46 | Números 9:15-23 | 5 | 1 | Confirmar: 9:15-23, nube y dirección del campamento. |
| 47 | Proverbios 16:9 | 5 | 1 | Ajustar: 16:1-9, planes humanos y dirección de Jehová; no fusionar por libro con otros proverbios. |
| 48 | Salmos 139:23-24 | 5 | 2 | Ajustar: 139:19-24, petición final de examen y dirección; conservar el salmo como contexto mayor. |
| 49 | Salmos 19:7-11 | 5 | 3 | Fusionar con #96: 19:7-11, estrofa sobre la ley de Jehová. |
| 50 | Salmos 33:6-9 | 5 | 2 | Fusionar con #99: 33:6-9, estrofa sobre creación por la palabra. |
| 51 | Salmos 50:10-12 | 5 | 2 | Ajustar: 50:7-15, reprensión del culto que olvida la soberanía divina. |
| 52 | Salmos 88 | 5 | 2 | Confirmar: Salmo 88 completo, lamento sin resolución explícita. |
| 53 | Santiago 3:13-18 | 5 | 2 | Fusionar con #101: 3:13-18, dos clases de sabiduría. |
| 54 | 2 Corintios 3:1 | 4 | 3 | Ampliar: 3:1-6, cartas de recomendación y suficiencia del ministerio. |
| 55 | 2 Corintios 8-9 | 4 | 1 | Dividir: 8:1-15; 8:16-24; 9:1-15. |
| 56 | Daniel 4:1 | 4 | 1 | Ampliar: 4:1-3, marco introductorio de la proclamación real; separado de la visión. |
| 57 | Daniel 4:17 | 4 | 1 | Ampliar: 4:10-17, visión del árbol y sentencia del vigilante. |
| 58 | Deuteronomio 30:19-20 | 4 | 1 | Fusionar con #25: 30:15-20. |
| 59 | Deuteronomio 33:8-10 | 4 | 2 | Ajustar: 33:8-11, bendición de Leví. |
| 60 | Éxodo 19-24 | 4 | 2 | Dividir en cuatro unidades: 19:1-25; 20:1-21; 20:22-23:33; 24:1-18. |
| 61 | Éxodo 28-29 | 4 | 2 | Dividir: 28:1-43, vestiduras; 29:1-46, consagración. |
| 62 | Éxodo 33:18-19 | 4 | 1 | Fusionar con #27: 33:12-23. |
| 63 | Éxodo 4:10-16 | 4 | 1 | Ajustar: 4:10-17, diálogo de la comisión de Moisés. |
| 64 | Filipenses 3:12-14 | 4 | 1 | Fusionar con #65: 3:12-16. |
| 65 | Filipenses 3:12-16 | 4 | 1 | Unidad base de #64: 3:12-16. |
| 66 | Hechos 17:16-31 | 4 | 2 | Fusionar con #5 y separar del resto de #124: 17:16-34. |
| 67 | Hechos 19 | 4 | 2 | Dividir: 19:1-10; 19:11-20; 19:21-41. |
| 68 | Isaías 11:1-2 | 4 | 2 | Fusionar con #35 y #128: 11:1-10. |
| 69 | Isaías 44:24 | 4 | 3 | Ajustar: 44:24-28, anuncio de restauración y soberanía creadora. |
| 70 | Isaías 61:1-2 | 4 | 3 | Confirmar: 61:1-3, anuncio de buenas nuevas y restauración. |
| 71 | Jeremías 17:9 | 4 | 1 | Ajustar: 17:5-10, contraste entre confianza humana y confianza en Jehová. |
| 72 | Jeremías 1:4-10 | 4 | 1 | Confirmar: 1:4-10, vocación profética de Jeremías. |
| 73 | Job 28:28 | 4 | 2 | Ajustar: 28:20-28, conclusión del poema sobre la sabiduría. |
| 74 | Lamentaciones 3:19-26 | 4 | 2 | Fusionar con #75: 3:19-26, estrofa de esperanza. |
| 75 | Lamentaciones 3:22-23 | 4 | 1 | Fusionar con #74: 3:19-26. |
| 76 | Levítico 10:8-11 | 4 | 2 | Confirmar: 10:8-11, instrucción sacerdotal tras la muerte de Nadab y Abiú. |
| 77 | Lucas 16:1 | 4 | 3 | Ampliar: 16:1-9, parábola del mayordomo injusto; distinguir la aplicación posterior 16:10-13. |
| 78 | Lucas 24 | 4 | 3 | Dividir en cuatro escenas: 24:1-12; 24:13-35; 24:36-49; 24:50-53. |
| 79 | Lucas 24:50-53 | 4 | 2 | Fusionar como escena final de #78: 24:50-53; no representa todo el capítulo. |
| 80 | Lucas 3:7-14 | 4 | 2 | Confirmar: 3:7-14, exhortaciones éticas de Juan el Bautista. |
| 81 | Lucas 5:27-32 | 4 | 1 | Confirmar: 5:27-32, llamado de Leví y comida con publicanos. |
| 82 | Marcos 10:1 | 4 | 2 | Ampliar: 10:1-12, controversia sobre el divorcio. |
| 83 | Marcos 14:36 | 4 | 3 | Ampliar: 14:32-42, oración de Jesús en Getsemaní. |
| 84 | Marcos 6:34 | 4 | 1 | Ampliar: 6:30-44, compasión y alimentación de los cinco mil. |
| 85 | Mateo 17:5 | 4 | 3 | Ampliar: 17:1-8, transfiguración y voz celestial. |
| 86 | Mateo 25:2 | 4 | 3 | Ampliar: 25:1-13, parábola de las diez vírgenes. |
| 87 | Números 18:1-7 | 4 | 1 | Confirmar: 18:1-7, responsabilidades sacerdotales y levíticas. |
| 88 | Números 23:1 | 4 | 1 | Ampliar: 23:1-12, preparación y primer oráculo de Balaam. |
| 89 | Proverbios 16:18 | 4 | 1 | Ajustar: 16:16-19, contraste entre orgullo y humildad. |
| 90 | Proverbios 16:3 | 4 | 2 | Ajustar: 16:1-3, encomendar las obras a Jehová; no unir automáticamente con 16:9. |
| 91 | Proverbios 18:1 | 4 | 3 | Ajustar: 18:1-8, proverbios sobre aislamiento, sabiduría y palabras. |
| 92 | Proverbios 22:6 | 4 | 2 | Ajustar: 22:1-6, instrucción y formación en el marco sapiencial. |
| 93 | Proverbios 28:1 | 4 | 1 | Ajustar: 28:1-2, contraste entre impío y justo. |
| 94 | Proverbios 31:8-9 | 4 | 1 | Ampliar: 31:1-9, instrucción del rey Lemuel. |
| 95 | Salmos 16:8-11 | 4 | 2 | Unidad base de #17: 16:8-11. |
| 96 | Salmos 19:7-9 | 4 | 3 | Unidad base de #49: 19:7-11. |
| 97 | Salmos 23 | 4 | 1 | Confirmar: Salmo 23 completo, salmo de confianza. |
| 98 | Salmos 29:1-2 | 4 | 1 | Ampliar: Salmo 29:1-11, himno de la voz y majestad de Jehová. |
| 99 | Salmos 33:6 | 4 | 2 | Unidad base de #50: 33:6-9. |
| 100 | Salmos 78:1-8 | 4 | 1 | Confirmar: 78:1-8, prólogo didáctico del salmo histórico. |
| 101 | Santiago 3:17-18 | 4 | 1 | Unidad base de #53: 3:13-18. |
| 102 | Tito 1 | 4 | 3 | Dividir: 1:1-4; 1:5-9; 1:10-16. |
| 103 | 1 Corintios 4:1-5 | 3 | 1 | Confirmar: 4:1-5, mayordomía y juicio del ministerio apostólico. |
| 104 | 1 Reyes 22:1-28 | 3 | 1 | Dividir: 22:1-14, consejo; 22:15-28, profecía y conflicto con Micaías. |
| 105 | 1 Samuel 15:29 | 3 | 1 | Ampliar: 15:10-35, rechazo de Saúl y confrontación con Samuel. |
| 106 | 2 Corintios 13:1 | 3 | 2 | Ampliar: 13:1-10, advertencia y examen antes de la visita. |
| 107 | 2 Timoteo 1:13-14 | 3 | 1 | Ajustar: 1:8-14, guardar el buen depósito en el contexto de sufrimiento y fidelidad. |
| 108 | Apocalipsis 6:9-11 | 3 | 1 | Confirmar: 6:9-11, quinto sello y clamor de los mártires. |
| 109 | Deuteronomio 24:14-15 | 3 | 1 | Confirmar: 24:14-15, protección del jornalero vulnerable. |
| 110 | Eclesiastés 2:1-26 | 3 | 1 | Dividir: 2:1-11; 2:12-17; 2:18-26. |
| 111 | Eclesiastés 7:15 | 3 | 1 | Ajustar: 7:15-18, observación sobre justicia, maldad y temor de Dios. |
| 112 | Esdras 8:21-23 | 3 | 1 | Confirmar: 8:21-23, ayuno y oración antes del viaje. |

## 5. Casos de control que deben conservarse al ampliar missing[]

- Daniel 4:1 y 4:17 son unidades distintas: marco de proclamación (4:1-3) y visión del árbol (4:10-17).
- Job 11:7-9 y Job 42:2 pertenecen a discursos distintos.
- Salmos 102 y 104 son poemas completos independientes.
- Lucas 24:50-53 es únicamente la escena de ascensión.
- Juan 7:53-8:11 debe llevar una nota crítica textual transparente; no se debe ocultar su ausencia en testigos griegos antiguos importantes ni presentarlo sin cautela como parte indiscutida del texto original.
- Números 31:16, 1 Samuel 15:29 y 2 Corintios 13:1 no se tratarán como unidades de un solo versículo.
- Proverbios 16:3, 16:9, 16:18, 18:1, 22:6 y 28:1 no se fusionarán por compartir libro o capítulo.

## 6. Estado y siguiente control

Esta revisión contextual identifica separaciones y ampliaciones que la agrupación geométrica no detecta. Sin embargo, antes de declarar el umbral de 100 unidades reales cumplido, debe ejecutarse una segunda pasada con el texto RV1909 completo, verificando cada límite propuesto, especialmente las divisiones narrativas, los oráculos y los proverbios. Los candidatos posteriores a #112 deben recorrerse en orden de prioridad si esa comprobación reduce el número de unidades confirmadas por debajo de 100.

**No redactar comentarios nuevos todavía.** No se modificaron Estudios, Defensa, Evaluaciones ni Diccionario. No se publicó APK/AAB ni se fusionó el PR.
