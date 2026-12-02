import 'dart:convert';
import 'dart:io';

import 'package:currency_trends/data/file_rate_store.dart';
import 'package:currency_trends/domain/abstractions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  late Directory folder;
  late File file;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('rates-store-');
    file = File('${folder.path}/cache/rates.json');
  });

  tearDown(() => folder.deleteSync(recursive: true));

  test('no file means an empty store', () async {
    expect(await FileRateStore(file).loadAll(), isEmpty);
  });

  test('saved days are read back by a new instance (restart)', () async {
    final day = ratesOn(DateTime.utc(2026, 12, 2));
    await FileRateStore(file).saveAll([day]);

    final loaded = (await FileRateStore(file).loadAll())[DateTime.utc(2026, 12, 2)]!;

    expect(loaded.currencies, day.currencies);
    expect(loaded.retrievedAt, day.retrievedAt);
    expect(file.existsSync(), isTrue);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test('saving merges with stored days and replaces the same date', () async {
    final store = FileRateStore(file);
    await store.saveAll([ratesOn(DateTime.utc(2026, 12, 1)), ratesOn(DateTime.utc(2026, 12, 2))]);
    await store.saveAll([ratesOn(DateTime.utc(2026, 12, 2), eurRate: 21)]);

    final days = await store.loadAll();

    expect(days.keys, unorderedEquals([DateTime.utc(2026, 12, 1), DateTime.utc(2026, 12, 2)]));
    expect(days[DateTime.utc(2026, 12, 2)]!.find('EUR')!.rateInMdl, 21);
  });

  test('days older than keepDays are dropped', () async {
    final store = FileRateStore(file, keepDays: 30);
    await store.saveAll([ratesOn(DateTime.utc(2026, 10, 1)), ratesOn(DateTime.utc(2026, 12, 2))]);

    expect((await store.loadAll()).keys, [DateTime.utc(2026, 12, 2)]);
  });

  test('MDL is not written but restored on load', () async {
    await FileRateStore(file).saveAll([ratesOn(DateTime.utc(2026, 12, 2))]);

    expect(file.readAsStringSync(), isNot(contains('"MDL"')));
    expect((await FileRateStore(file).loadAll()).values.single.find('MDL'), isNotNull);
  });

  test('damaged file is treated as empty', () async {
    for (final content in ['', 'not json', '{"days": 5}', '[]', '{"days":[{"date":"2026-12-02"}]}']) {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
      expect(await FileRateStore(file).loadAll(), isEmpty, reason: content);
    }
  });

  test('invalid entries are skipped, valid ones kept', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(jsonEncode({
      'days': [
        {'date': 'yesterday', 'retrievedAt': '2026-12-02T08:00:00Z', 'currencies': []},
        {
          'date': '2026-12-02',
          'retrievedAt': '2026-12-02T08:00:00Z',
          'currencies': [
            {'code': 'EUR', 'name': 'Euro', 'nominal': 1, 'rateInMdl': 20.15},
            {'code': 'BAD', 'nominal': 0, 'rateInMdl': 1},
          ],
        },
      ],
    }));

    final days = await FileRateStore(file).loadAll();

    expect(days.keys, [DateTime.utc(2026, 12, 2)]);
    expect(days.values.single.currencies.map((c) => c.code), ['EUR', 'MDL']);
  });

  test('a folder in place of the file makes saving fail with a store error', () async {
    Directory(file.path).createSync(recursive: true);

    await expectLater(FileRateStore(file).saveAll([ratesOn(DateTime.utc(2026, 12, 2))]), throwsA(isA<RateStoreException>()));
  });
}
