import 'package:planetxt_cli/src/config.dart';
import 'package:test/test.dart';

void main() {
  group('defaults', () {
    test('a machine that names nothing keeps every choice at the default',
        () {
      const config = CliConfig();
      expect(config.root, isNull);
      expect(config.dailiesFolder, 'dailies');
      expect(config.dailyFileNameTemplate, 'YYYYMMDD');
      expect(config.logHeaderRegex, CliConfig.defaults.logHeaderRegex);
      expect(config.notesOnlyInNotesChapter, isFalse);
    });

    test('copyWith replaces the root and keeps the rest', () {
      const before = CliConfig(
        root: '/old',
        dailiesFolder: 'notes/Dailies',
        dailyFileNameTemplate: 'YYYY-MM-DD',
        notesOnlyInNotesChapter: true,
      );
      final after = before.copyWith(root: '/new');
      expect(after.root, '/new');
      expect(after.dailiesFolder, 'notes/Dailies');
      expect(after.dailyFileNameTemplate, 'YYYY-MM-DD');
      expect(after.notesOnlyInNotesChapter, isTrue);
    });
  });

  group('the root, machine\'s one fact', () {
    String? environment;
    late String? Function() previous;

    setUp(() {
      previous = CliConfig.environmentRoot;
      environment = null;
      CliConfig.environmentRoot = () => environment;
    });

    tearDown(() => CliConfig.environmentRoot = previous);

    test('the flag has the first word, the environment the next', () {
      environment = '/from/env';
      expect(CliConfig.resolveRoot(flag: ' /from/flag '), '/from/flag');
      expect(CliConfig.resolveRoot(), '/from/env');
    });

    test('the app\'s stored root answers when none else speaks', () {
      expect(CliConfig.resolveRoot(appValues: {'root': '/from/app'}),
          '/from/app');
      environment = '/from/env';
      expect(CliConfig.resolveRoot(appValues: {'root': '/from/app'}),
          '/from/env');
    });

    test('silence of every kind says no root', () {
      expect(CliConfig.resolveRoot(flag: '  ', appValues: {'root': ''}),
          isNull);
      expect(CliConfig.resolveRoot(), isNull);
    });

    test('a stored root that is no text is refused', () {
      expect(() => CliConfig.resolveRoot(appValues: {'root': 7}),
          throwsA(isA<CliFailure>()));
    });
  });

  group('the dailies folder as a word', () {
    test('it is normalised', () {
      expect(CliConfig.normaliseFolder(r'notes\Dailies/', where: 'test'),
          'notes/Dailies');
      expect(CliConfig.normaliseFolder('./days//', where: 'test'), 'days');
      expect(CliConfig.normaliseFolder('  ', where: 'test'), isNull);
      expect(CliConfig.normaliseFolder(null, where: 'test'), isNull);
    });

    test('it must stay inside the root', () {
      for (final outside in ['/etc', '../outside', r'C:\days', '.']) {
        expect(() => CliConfig.normaliseFolder(outside, where: 'test'),
            throwsA(isA<CliFailure>()));
      }
    });
  });
}
