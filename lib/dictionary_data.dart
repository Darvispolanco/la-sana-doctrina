/// Modelo y catálogo de términos teológicos de La Sana Doctrina.
/// Separado de la interfaz para permitir exportación y sincronización autónomas.
import 'dictionary_extra.dart';
import 'dictionary_tranche_02.dart';
import 'dictionary_tranche_03.dart';
import 'dictionary_tranche_04.dart';
import 'dictionary_tranche_05.dart';
import 'dictionary_tranche_06.dart';
import 'dictionary_tranche_07.dart';
import 'dictionary_tranche_08.dart';

class DictionaryTerm {
  final String term;
  final String definition;
  final String category;
  final String references;
  final String context;

  const DictionaryTerm(
    this.term,
    this.definition,
    this.category,
    this.references, {
    this.context = '',
  });

  factory DictionaryTerm.fromJson(Map<String, dynamic> json) => DictionaryTerm(
        json['term'] as String,
        json['definition'] as String,
        json['category'] as String,
        json['references'] as String,
        context: json['context'] as String? ?? '',
      );
}

final List<DictionaryTerm> dictionaryTerms = [
  DictionaryTerm('Adopción', 'Acto de gracia por el que Dios recibe como hijos a quienes están unidos a Cristo.', 'Salvación', 'Romanos 8:15-17; Gálatas 4:4-7'),
  DictionaryTerm('Adoración', 'Respuesta reverente de amor, honra y obediencia que se dirige a Dios.', 'Vida cristiana', 'Juan 4:23-24; Romanos 12:1'),
  DictionaryTerm('Atributo divino', 'Perfección propia del ser y carácter de Dios, como su santidad, amor y eternidad.', 'Teología', 'Éxodo 34:6-7; Salmo 90:2'),
  DictionaryTerm('Bautismo', 'Ordenanza de Cristo que expresa públicamente la fe y la identificación del creyente con Él.', 'Iglesia', 'Mateo 28:19; Romanos 6:3-4'),
  DictionaryTerm('Biblia', 'Conjunto de los escritos del Antiguo y Nuevo Testamento recibidos por la Iglesia como Escritura inspirada.', 'Escritura', '2 Timoteo 3:16-17; 2 Pedro 1:20-21'),
  DictionaryTerm('Canon bíblico', 'Conjunto de libros reconocidos como parte de las Sagradas Escrituras.', 'Escritura', 'Lucas 24:44; 2 Timoteo 3:16'),
  DictionaryTerm('Cristo', 'Título que significa Ungido y designa a Jesús como el Mesías prometido.', 'Cristología', 'Mateo 16:16; Hechos 2:36'),
  DictionaryTerm('Deidad', 'Naturaleza divina; la Escritura afirma que el Hijo posee plenamente la naturaleza de Dios.', 'Trinidad', 'Juan 1:1; Colosenses 2:9'),
  DictionaryTerm('Dios', 'El único Creador y Señor eterno, infinito, santo y soberano sobre todo lo creado.', 'Teología', 'Deuteronomio 6:4; Isaías 45:5'),
  DictionaryTerm('Doctrina', 'Enseñanza que debe formularse y evaluarse conforme al testimonio completo de las Escrituras.', 'Teología', 'Tito 2:1; 2 Timoteo 3:16'),
  DictionaryTerm('Encarnación', 'Acto por el cual el Hijo eterno asumió verdadera naturaleza humana sin dejar de ser divino.', 'Cristología', 'Juan 1:14; Filipenses 2:6-8'),
  DictionaryTerm('Espíritu Santo', 'Tercera persona divina, quien enseña, santifica, consuela y glorifica al Hijo.', 'Trinidad', 'Juan 14:16-17,26; Hechos 5:3-4'),
  DictionaryTerm('Exégesis', 'Estudio cuidadoso de un pasaje para establecer su sentido según su contexto y lenguaje.', 'Hermenéutica', 'Nehemías 8:8; 2 Timoteo 2:15'),
  DictionaryTerm('Fe', 'Confianza en Dios y en su promesa, que recibe a Cristo y se expresa en obediencia.', 'Salvación', 'Romanos 3:28; Hebreos 11:1,6'),
  DictionaryTerm('Gracia', 'Favor inmerecido de Dios, manifestado en la salvación que concede por medio de Jesucristo.', 'Salvación', 'Efesios 2:8-9; Tito 2:11'),
  DictionaryTerm('Herejía', 'Enseñanza que se aparta de la verdad apostólica y contradice el testimonio bíblico.', 'Doctrina', 'Gálatas 1:8-9; 2 Pedro 2:1'),
  DictionaryTerm('Hijo de Dios', 'Designación bíblica de Jesucristo que expresa su relación única con el Padre y su identidad divina.', 'Trinidad', 'Juan 1:18; Juan 5:18-23'),
  DictionaryTerm('Hermenéutica', 'Principios y métodos para interpretar responsablemente los textos bíblicos.', 'Hermenéutica', 'Lucas 24:27; 2 Pedro 3:16'),
  DictionaryTerm('Inspiración', 'Obra del Espíritu por la que las Escrituras fueron dadas mediante autores humanos.', 'Escritura', '2 Timoteo 3:16; 2 Pedro 1:21'),
  DictionaryTerm('Justificación', 'Declaración de Dios por la que considera justo al pecador que recibe a Cristo por la fe.', 'Salvación', 'Romanos 3:24-28; 5:1'),
  DictionaryTerm('Logos', 'Término griego traducido como Verbo o Palabra, aplicado a Jesucristo en Juan 1.', 'Cristología', 'Juan 1:1-3,14'),
  DictionaryTerm('Monoteísmo', 'Confesión de que existe un solo Dios verdadero.', 'Teología', 'Deuteronomio 6:4; Isaías 44:6'),
  DictionaryTerm('Omnipotencia', 'Perfección divina por la que Dios puede realizar todo lo que corresponde a su voluntad santa.', 'Teología', 'Génesis 18:14; Lucas 1:37'),
  DictionaryTerm('Omnipresencia', 'Perfección divina por la que Dios está presente en todo lugar y no está limitado por el espacio.', 'Teología', 'Salmo 139:7-10; Jeremías 23:23-24'),
  DictionaryTerm('Omnisciencia', 'Conocimiento perfecto y completo que Dios posee de todas las cosas.', 'Teología', 'Salmo 147:5; Hebreos 4:13'),
  DictionaryTerm('Padre', 'Primera persona de la Trinidad, distinta del Hijo y del Espíritu Santo, y plenamente Dios.', 'Trinidad', 'Mateo 3:16-17; Juan 17:1-5'),
  DictionaryTerm('Pecado', 'Rebelión y transgresión contra Dios que afecta la relación humana con Él.', 'Salvación', 'Romanos 3:23; 1 Juan 3:4'),
  DictionaryTerm('Persona divina', 'Distinción personal real en el único ser de Dios; Padre, Hijo y Espíritu Santo no son la misma persona.', 'Trinidad', 'Mateo 28:19; Juan 14:16-17'),
  DictionaryTerm('Propiciación', 'Obra de Cristo que satisface la justicia divina y trata con el pecado mediante su sacrificio.', 'Salvación', 'Romanos 3:25; 1 Juan 2:2'),
  DictionaryTerm('Redención', 'Liberación del pecado mediante el precio de la obra sacrificial de Jesucristo.', 'Salvación', 'Efesios 1:7; 1 Pedro 1:18-19'),
  DictionaryTerm('Regeneración', 'Obra del Espíritu Santo por la que Dios da nueva vida al pecador.', 'Salvación', 'Juan 3:5-8; Tito 3:5'),
  DictionaryTerm('Revelación', 'Acción por la que Dios se da a conocer mediante sus obras y, de manera culminante, en Jesucristo.', 'Escritura', 'Hebreos 1:1-3; Juan 1:18'),
  DictionaryTerm('Santificación', 'Obra de Dios por la que el creyente es apartado para Él y crece en una vida conforme a Cristo.', 'Salvación', '1 Tesalonicenses 4:3; 5:23'),
  DictionaryTerm('Soberanía', 'Autoridad suprema de Dios sobre la creación y la historia, ejercida con justicia y sabiduría.', 'Teología', 'Salmo 103:19; Daniel 4:35'),
  DictionaryTerm('Trinidad', 'Doctrina bíblica que confiesa un solo Dios en tres personas distintas: Padre, Hijo y Espíritu Santo.', 'Trinidad', 'Mateo 28:19; 2 Corintios 13:14'),
  DictionaryTerm('Unidad divina', 'Verdad de que Dios es uno en esencia y no existen tres dioses.', 'Trinidad', 'Deuteronomio 6:4; Isaías 45:5'),
  DictionaryTerm('Verbo', 'Nombre con el que Juan presenta al Hijo eterno, quien estaba con Dios y era Dios.', 'Cristología', 'Juan 1:1-3,14'),
  DictionaryTerm('Verdad', 'Aquello que corresponde plenamente a la realidad y al carácter de Dios; su Palabra es verdad.', 'Escritura', 'Juan 14:6; 17:17'),
  DictionaryTerm('Vida eterna', 'Vida que procede de Dios y consiste en conocerle por medio de Jesucristo.', 'Salvación', 'Juan 17:3; 1 Juan 5:11-12'),
  DictionaryTerm('Comunión', 'Participación y relación compartida entre Dios y los creyentes, y entre los miembros de la Iglesia.', 'Iglesia', '1 Corintios 1:9; 1 Juan 1:3'),
  DictionaryTerm('Concupiscencia', 'Deseo desordenado que puede conducir al pecado cuando gobierna la voluntad.', 'Ética bíblica', 'Santiago 1:14-15; 1 Juan 2:16'),
  DictionaryTerm('Discernimiento', 'Capacidad de evaluar enseñanzas y conductas a la luz de la verdad revelada.', 'Doctrina', 'Hebreos 5:14; 1 Juan 4:1'),
  DictionaryTerm('Elección', 'Propósito soberano de Dios al escoger en Cristo conforme a su voluntad y gracia.', 'Salvación', 'Efesios 1:4-5; Romanos 8:29-30'),
  DictionaryTerm('Evangelio', 'Buena noticia de la obra salvadora de Dios en la muerte y resurrección de Jesucristo.', 'Salvación', '1 Corintios 15:1-4; Romanos 1:16'),
  DictionaryTerm('Expiación', 'Obra sacrificial de Cristo por la que se trata con el pecado y se abre el camino de reconciliación.', 'Salvación', 'Hebreos 9:26; 1 Pedro 2:24'),
  DictionaryTerm('Fe apostólica', 'Contenido del evangelio entregado por los apóstoles y recibido por la Iglesia.', 'Doctrina', 'Judas 3; Hechos 2:42'),
  DictionaryTerm('Glorificación', 'Consumación de la salvación cuando los creyentes serán transformados plenamente a semejanza de Cristo.', 'Salvación', 'Romanos 8:30; Filipenses 3:20-21'),
  DictionaryTerm('Imputación', 'Atribución o reconocimiento legal; Pablo explica que la justicia es contada al que cree.', 'Salvación', 'Romanos 4:3-8; 2 Corintios 5:21'),
  DictionaryTerm('Mediador', 'Aquel que interviene para reconciliar; Jesucristo es el único mediador entre Dios y los seres humanos.', 'Cristología', '1 Timoteo 2:5; Hebreos 8:6'),
  DictionaryTerm('Mesías', 'Título de origen hebreo equivalente a Cristo: el Ungido prometido por Dios.', 'Cristología', 'Salmo 2:2; Juan 1:41'),
  DictionaryTerm('Pacto', 'Compromiso establecido por Dios que expresa su relación y promesas hacia su pueblo.', 'Teología bíblica', 'Génesis 17:7; Lucas 22:20'),
  DictionaryTerm('Presciencia', 'Conocimiento previo de Dios; debe interpretarse atendiendo al uso de cada pasaje.', 'Teología', 'Hechos 2:23; 1 Pedro 1:2'),
  DictionaryTerm('Reconciliación', 'Restablecimiento de la relación con Dios por medio de la muerte de Jesucristo.', 'Salvación', 'Romanos 5:10-11; 2 Corintios 5:18-19'),
  DictionaryTerm('Resurrección', 'Levantamiento de entre los muertos; Jesucristo resucitó corporalmente y es primicia de los creyentes.', 'Cristología', 'Lucas 24:39; 1 Corintios 15:20-22'),
  DictionaryTerm('Unigénito', 'Término bíblico que expresa la singularidad de la relación del Hijo con el Padre.', 'Cristología', 'Juan 1:14,18; 3:16'),
  DictionaryTerm('Paráclito', 'Término griego usado para el Consolador o Ayudador prometido por Jesús, referido al Espíritu Santo.', 'Trinidad', 'Juan 14:16,26; 15:26'),

  ...additionalDictionaryEntries.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche02.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche03.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche04.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche05.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche06.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche07.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
  ...dictionaryTranche08.map((entry) => DictionaryTerm(
        entry['term']!,
        entry['definition']!,
        entry['category']!,
        entry['references']!,
        context: entry['context']!,
      )),
];

