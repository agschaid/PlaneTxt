import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:planetxt/providers/backlog_provider.dart';
import 'package:planetxt/services/file_monitor_service.dart';
import 'package:planetxt/services/file_store/io_file_store.dart';
import 'package:planetxt/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late Directory root;
  late File file;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('planetxt_monitor_');
    root = Directory('${tempDir.path}/Org')..createSync();
    StorageService().useStoreForTesting(
        IoFileStore(root), Directory('${tempDir.path}/private')..createSync());
    file = File('${root.path}/dailies/backlog.md')
      ..createSync(recursive: true);
    // The service is one instance for the whole app, so what it saw of the
    // last test's file is forgotten before this one's is asked about.
    FileMonitorService().forgetBacklogSighting();
  });

  tearDown(() {
    FileMonitorService().onBacklogChanged = null;
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// A time a beat later than the file's, so a write is a different moment
  /// even where a clock only keeps milliseconds.
  void advance() {
    final next = file.lastModifiedSync().add(const Duration(seconds: 3));
    file.setLastModifiedSync(next);
  }

  group('the monitor\'s beat on the backlog file', () {
    test('the first look only records what it found', () async {
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };
      file.writeAsStringSync('a line piped in\n');

      await FileMonitorService().checkBacklogFile();
      expect(beats, 0, reason: 'a start is not a write');

      await FileMonitorService().checkBacklogFile();
      expect(beats, 0, reason: 'nothing moved between the two beats');
    });

    test('a line an outside program piped in is a change', () async {
      await FileMonitorService().checkBacklogFile();
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };

      file.writeAsStringSync('a line piped in\n');
      advance();
      await FileMonitorService().checkBacklogFile();
      expect(beats, 1);

      // A file that has not moved since costs no refresh of the dot.
      await FileMonitorService().checkBacklogFile();
      expect(beats, 1);
    });

    test('a pile taken away entirely is a change too', () async {
      file.writeAsStringSync('all dealt with\n');
      await FileMonitorService().checkBacklogFile();
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };

      file.deleteSync();
      await FileMonitorService().checkBacklogFile();
      expect(beats, 1);
    });

    test('a file that is nowhere, and was nowhere, is quiet', () async {
      file.deleteSync();
      var beats = 0;
      FileMonitorService().onBacklogChanged = () async { beats++; };

      await FileMonitorService().checkBacklogFile();
      await FileMonitorService().checkBacklogFile();
      expect(beats, 0);
    });
  });

  group('the dot\'s provider', () {
    test('it counts what waits, and the count falls as the lines do',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('one\n- [ ] two\n>> - [ ] three\n');
      await provider.refresh();
      expect(provider.waitingCount, 1);
      expect(provider.hasWaiting, isTrue);
      expect(provider.aside.map((l) => l.text), ['>> - [ ] three']);

      // The tab's ways out all end in a write, and the dot has to fall in
      // the same breath as the line goes.
      await provider.save('- [ ] one\n');
      expect(provider.waitingCount, 0);
      expect(provider.hasWaiting, isFalse);
      expect(provider.error, isNull);
      provider.dispose();
    });

    test('a line piped in while the app is open reaches the dot', () async {
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.waitingCount, 0);
      // The beat has to have seen the file once before it can miss a change
      // to it, which is what a start does in the app.
      await FileMonitorService().checkBacklogFile();

      file.writeAsStringSync('a line piped in\n');
      advance();
      // The beat asks for the read itself, so this await is the dot's
      // refresh too.
      await FileMonitorService().checkBacklogFile();

      expect(provider.waitingCount, 1);
      provider.dispose();
    });

    test('a file that moved under a save is shown as it is, not as it was',
        () async {
      final provider = BacklogProvider();
      file.writeAsStringSync('mine to keep\n');
      await provider.refresh();
      expect(provider.waitingCount, 1);

      // Another hand - the Notes tab, a sync, a shell - gets in first.
      file.writeAsStringSync('a line from elsewhere\nand one more\n');
      advance();

      final saved = await provider.save('what this tab meant to write\n');
      expect(saved, isNull, reason: 'the write was refused, not won');
      expect(provider.waitingCount, 2);
      expect(provider.content, contains('a line from elsewhere'));
      provider.dispose();
    });

    test('a folder with no backlog is empty rather than broken', () async {
      file.deleteSync();
      final provider = BacklogProvider();
      await provider.refresh();
      expect(provider.waitingCount, 0);
      expect(provider.isRead, isTrue);
      expect(provider.error, isNull);
      expect(provider.content, isEmpty);
      provider.dispose();
    });
  });
}
