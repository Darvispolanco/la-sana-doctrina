import 'package:flutter_test/flutter_test.dart';
import 'package:la_sana_doctrina/content_update_service.dart';

void main() {
  test('solo acepta rutas de contenido conocidas y sin traversal', () {
    expect(
      ContentUpdateService.isAllowedContentPath('defensa/081_un_solo_dios.md'),
      isTrue,
    );
    expect(ContentUpdateService.isAllowedContentPath('estudios/001.json'), isTrue);
    expect(
      ContentUpdateService.isAllowedContentPath('exegesis/study_104_addendum.json'),
      isTrue,
    );
    expect(
      ContentUpdateService.fallbackAssetPath('exegesis/study_104_addendum.json'),
      'assets/exegesis/study_104_addendum.json',
    );
    expect(
      ContentUpdateService.isAllowedContentPath('evaluaciones/la_trinidad.json'),
      isTrue,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('diccionario/terminos.json'),
      isTrue,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('config/donations.json'),
      isTrue,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('config/../../secrets.json'),
      isFalse,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('perfil/la-sana-doctrina-portada.png'),
      isTrue,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('perfil/portada.png'),
      isFalse,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('perfil/la-sana-doctrina-portada.svg'),
      isFalse,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('estudios/../../secrets.json'),
      isFalse,
    );
    expect(
      ContentUpdateService.isAllowedContentPath('https://example.com/file.md'),
      isFalse,
    );
  });
}
