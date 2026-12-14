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


---

## 7. Rebase obligatorio del inventario — artefacto #1086

**Registro de reanudación:** la selección quedó rebasada en el commit `54e6729448eb5cfa7460bafe3110e9ffdbcc6990`. Se solicita la ejecución de las validaciones de rama para esta actualización documental.

**Fuente vigente:** PR #133, HEAD `6c077c804d038fb609b31954e2da7c8764120a95`; workflow #1086, run `48921081444`; artefacto `exegesis-coverage-1086`, ID `16592314846`, asociado exactamente a ese SHA. El artefacto anterior #1004 queda obsoleto para selección y métricas.

### Métricas reproducibles de #1086

- `source_files`: 111
- `citation_occurrences`: 19.953
- `unique_reference_forms`: 5.362
- `unique_verse_intervals`: 5.283
- `covered_unique_intervals`: 4.330
- `missing_unique_intervals`: 953
- `partially_covered_unique_intervals`: 113 (subconjunto de los 953 pendientes)
- `unique_atomic_verses`: 14.288
- `covered_atomic_verses`: 8.011
- `missing_atomic_verses`: 6.277
- `curated_commentaries`: 586
- `covered_reference_forms`: 4.395
- `missing_reference_forms`: 967
- `invalid_extracted_reference_forms`: 0
- `invalid_corpus_scope_count`: 0
- Cobertura de intervalos: 4.330 / 5.283 = **81,96 %**.

El gate editorial `audit_content_quality.py --strict`, la validación bíblica, la auditoría exegética, las pruebas, el análisis y el job completo del workflow #1086 terminaron en éxito. La publicación Shorebird/APK se omitió; no forma parte de esta tarea.

### Los primeros 112 intervalos de missing[] de #1086

Esta tabla reemplaza la preselección de #1004. Los valores están en el orden real de prioridad del artefacto y las formas están normalizadas en minúsculas por el auditor. No se presentan como 112 unidades literarias: las filas son intervalos de missing[] y deben pasar clasificación contextual individual.

| # | Intervalo normalizado | Ocurrencias | Fuentes |
|---:|---|---:|---:|
| 1 | tito 1 | 4 | 3 |
| 2 | exodo 34 | 3 | 1 |
| 3 | exodo 7:1-2 | 3 | 1 |
| 4 | genesis 14:18-22 | 3 | 2 |
| 5 | hechos 9:31 | 3 | 2 |
| 6 | job 1-2 | 3 | 2 |
| 7 | job 12:13 | 3 | 1 |
| 8 | job 29-31 | 3 | 1 |
| 9 | job 4-27 | 3 | 1 |
| 10 | josue 13:22 | 3 | 1 |
| 11 | josue 21:45 | 3 | 1 |
| 12 | juan 3:13 | 3 | 1 |
| 13 | juan 7:16-18 | 3 | 1 |
| 14 | juan 9 | 3 | 1 |
| 15 | jueces 6:34 | 3 | 1 |
| 16 | lamentaciones 3:1 | 3 | 1 |
| 17 | levitico 10:1-3 | 3 | 1 |
| 18 | levitico 18:21 | 3 | 1 |
| 19 | levitico 19:35-36 | 3 | 1 |
| 20 | lucas 14:12-14 | 3 | 1 |
| 21 | lucas 17:20-21 | 3 | 2 |
| 22 | marcos 10:18 | 3 | 2 |
| 23 | marcos 10:35-45 | 3 | 2 |
| 24 | marcos 12:1 | 3 | 1 |
| 25 | marcos 14:61-62 | 3 | 2 |
| 26 | marcos 15:33-34 | 3 | 1 |
| 27 | marcos 2:1-12 | 3 | 2 |
| 28 | mateo 15:18-19 | 3 | 2 |
| 29 | mateo 25 | 3 | 2 |
| 30 | mateo 25:14-30 | 3 | 1 |
| 31 | mateo 27:45-46 | 3 | 1 |
| 32 | mateo 27:45-50 | 3 | 2 |
| 33 | mateo 2:1-6 | 3 | 3 |
| 34 | mateo 8:23-27 | 3 | 2 |
| 35 | miqueas 3:1-12 | 3 | 1 |
| 36 | numeros 31:8 | 3 | 1 |
| 37 | numeros 3:5-10 | 3 | 1 |
| 38 | oseas 6:6 | 3 | 1 |
| 39 | proverbios 10:1 | 3 | 3 |
| 40 | proverbios 21:1 | 3 | 1 |
| 41 | proverbios 21:5 | 3 | 1 |
| 42 | proverbios 27:1 | 3 | 1 |
| 43 | proverbios 3:5-7 | 3 | 1 |
| 44 | proverbios 4:23 | 3 | 2 |
| 45 | proverbios 6:6-11 | 3 | 1 |
| 46 | salmos 11:7 | 3 | 1 |
| 47 | salmos 136:1 | 3 | 2 |
| 48 | salmos 150:1-6 | 3 | 2 |
| 49 | salmos 19 | 3 | 2 |
| 50 | salmos 27:13-14 | 3 | 1 |
| 51 | salmos 27:4 | 3 | 1 |
| 52 | salmos 36:5 | 3 | 1 |
| 53 | salmos 40:6-8 | 3 | 1 |
| 54 | salmos 42 | 3 | 2 |
| 55 | salmos 42-43 | 3 | 1 |
| 56 | salmos 42:5 | 3 | 2 |
| 57 | salmos 45 | 3 | 2 |
| 58 | salmos 45:6-7 | 3 | 2 |
| 59 | salmos 82:3-4 | 3 | 1 |
| 60 | salmos 89 | 3 | 1 |
| 61 | salmos 90 | 3 | 2 |
| 62 | salmos 90:12 | 3 | 1 |
| 63 | salmos 95:1-7 | 3 | 1 |
| 64 | salmos 9:7-8 | 3 | 1 |
| 65 | tito 3:9-11 | 3 | 1 |
| 66 | 1 corintios 4:7 | 2 | 1 |
| 67 | 1 cronicas 17 | 2 | 1 |
| 68 | 1 reyes 16-21 | 2 | 1 |
| 69 | 1 reyes 16:29-34 | 2 | 1 |
| 70 | 1 reyes 18:1-46 | 2 | 1 |
| 71 | 1 reyes 19:1-18 | 2 | 1 |
| 72 | 1 reyes 21:1-29 | 2 | 1 |
| 73 | 1 timoteo 4 | 2 | 2 |
| 74 | 1 timoteo 4:13-16 | 2 | 2 |
| 75 | 2 corintios 2 | 2 | 2 |
| 76 | 2 corintios 3 | 2 | 1 |
| 77 | 2 corintios 3:4-18 | 2 | 1 |
| 78 | 2 corintios 6:14-18 | 2 | 1 |
| 79 | 2 corintios 6:16 | 2 | 2 |
| 80 | 2 corintios 7:9-11 | 2 | 1 |
| 81 | 2 reyes 17:7-18 | 2 | 1 |
| 82 | 2 reyes 17:7-23 | 2 | 2 |
| 83 | 2 reyes 25:1-12 | 2 | 1 |
| 84 | 2 reyes 25:1-21 | 2 | 2 |
| 85 | 2 reyes 5:15-27 | 2 | 1 |
| 86 | 2 reyes 9 | 2 | 1 |
| 87 | 2 reyes 9:1-37 | 2 | 1 |
| 88 | 2 samuel 23:1-2 | 2 | 1 |
| 89 | 2 tesalonicenses 1:5-10 | 2 | 2 |
| 90 | amos 2:6-8 | 2 | 1 |
| 91 | amos 3:1-2 | 2 | 1 |
| 92 | amos 5:18-20 | 2 | 1 |
| 93 | amos 5:18-24 | 2 | 2 |
| 94 | apocalipsis 15:3-4 | 2 | 1 |
| 95 | daniel 12 | 2 | 1 |
| 96 | daniel 3:16-18 | 2 | 1 |
| 97 | daniel 6:10 | 2 | 1 |
| 98 | deuteronomio 15:7-11 | 2 | 1 |
| 99 | deuteronomio 23:3-6 | 2 | 1 |
| 100 | deuteronomio 28:1-68 | 2 | 1 |
| 101 | deuteronomio 31:24-26 | 2 | 1 |
| 102 | deuteronomio 32:6 | 2 | 1 |
| 103 | deuteronomio 5 | 2 | 2 |
| 104 | deuteronomio 5:1-22 | 2 | 1 |
| 105 | deuteronomio 5:12-15 | 2 | 1 |
| 106 | eclesiastes 8:14 | 2 | 1 |
| 107 | esdras 1:1-4 | 2 | 1 |
| 108 | esdras 6:13-18 | 2 | 1 |
| 109 | esdras 7:10 | 2 | 1 |
| 110 | exodo 12-14 | 2 | 1 |
| 111 | exodo 15:22-26 | 2 | 1 |
| 112 | exodo 16:1-18 | 2 | 1 |

### Reglas de revalidación

1. No trasladar automáticamente las decisiones del inventario #1004: varios pasajes ya están cubiertos en #1086 y desaparecieron de missing[]; otros intervalos prioritarios cambiaron.
2. Los intervalos amplios de esta selección requieren división cuando atraviesan escenas, discursos, oráculos o poemas distintos. En particular: Tito 1; Job 1–2, 4–27 y 29–31; Salmos 42–43; Salmos 19, 42, 45, 89 y 90; 1 Reyes 16–21; 1 Timoteo 4; 2 Corintios 2–3; 2 Reyes 17, 25 y 9; Daniel 12; Deuteronomio 5 y 28; Éxodo 12–14.
3. Los solapamientos se fusionan solo cuando pertenecen al mismo párrafo, estrofa, escena o discurso. La coincidencia de capítulo o proximidad de versículos no basta.
4. Para cada unidad final deben registrarse rango ajustado, género, razón contextual, intervalos #1086 cubiertos y fuentes. Los versículos aislados se amplían a la unidad que les da sentido.
5. La cifra de 100 unidades literarias confirmadas permanece **sin certificar**. No iniciar redacción hasta completar esta revisión y alcanzar al menos 100 unidades distintas, coherentes y documentadas. Si las divisiones/fusiones reducen el total, continuar en el orden de missing[] del mismo artefacto hasta superar el umbral.
6. No modificar Estudios, Defensa, Evaluaciones ni Diccionario. Este documento es únicamente un registro de auditoría y selección.


## 6. Fotografía vigente — artefacto #1089 (13-12-2026)

**HEAD auditado:** `1478a77c6f70ac76197bf1d379a301a893c23fe9`.
**Workflow:** #1089, run `49113574833`, evento push.
**Artefacto:** `exegesis-coverage-1089`, artifact_id `16675324225`, ligado exactamente al HEAD anterior.

Métricas reproducidas desde `exegesis-coverage-report.json`:
- 111 archivos fuente; 19.953 ocurrencias.
- 5.362 formas de referencia únicas; 5.283 intervalos únicos.
- 4.348 intervalos cubiertos; 935 pendientes; cobertura 82,29 %.
- 108 intervalos parciales, incluidos dentro de los 935 pendientes.
- 14.288 versículos atómicos; 8.070 cubiertos y 6.218 pendientes.
- 591 comentarios curados; 4.414 formas cubiertas y 948 pendientes.
- 0 referencias extraídas inválidas y 0 ámbitos curatoriales inválidos.

El job de compilación terminó correctamente. Pasaron las pruebas de los auditores, el gate editorial, la validación RV1909, la auditoría exegética, la validación del catálogo, el análisis y las pruebas del proyecto. La publicación de APK/AAB y las operaciones Shorebird quedaron omitidas.

### Revisión literaria de los primeros 112 intervalos actuales

Se efectuó una primera clasificación estructural de los 112 primeros elementos del `missing[]` de este artefacto. Se identificaron duplicados por inclusión/solapamiento y bloques que requieren división (Job 4–27; Job 29–31; Juan 9; Mateo 25; Miqueas 3; 1 Reyes 16–21; 1 Timoteo 4; 2 Corintios 2; 2 Reyes 25 y 9; Daniel 12; Deuteronomio 28; Éxodo 12–14 y 25–31). También se ampliaron referencias aisladas a su contexto literario y se separaron proverbios individuales de los poemas completos.

La expansión y normalización preliminar produce **142 rangos de trabajo distintos**, después de deduplicar rangos finales idénticos. Esta cifra es un inventario candidato, **no una certificación de 142 unidades literarias**: aún falta cotejar todos los límites con el texto RV1909 integrado, revisar las divisiones de discursos poéticos y verificar que cada rango no incluya dos escenas ni corte una unidad mayor. En particular, Job 4–27, Éxodo 25–31 y los capítulos narrativos amplios requieren comprobación de cada límite.

Por la condición editorial establecida, no se autoriza todavía la redacción del lote. El siguiente paso es completar el registro candidato por candidato con las categorías (a)–(e), los rangos finales comprobados, el tipo literario, la razón contextual, los intervalos `missing[]` cubiertos y el número de fuentes. Si el recuento validado queda por debajo de 100, se continúa recorriendo `missing[]` en orden de prioridad.

No se modificaron `assets/exegesis/passage_commentaries.json` ni los módulos fuente Estudios/Defensa/Evaluaciones/Diccionario en esta actualización.
