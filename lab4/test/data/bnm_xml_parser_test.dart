import 'package:currency_trends/data/bnm_xml_parser.dart';
import 'package:currency_trends/domain/abstractions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

String xml(String date, [List<String> valutes = const []]) =>
    '<?xml version="1.0" encoding="UTF-8"?><ValCurs Date="$date" name="Official exchange rate">${valutes.join()}</ValCurs>';

String valute(String code, String nominal, String value, {String name = 'Name'}) =>
    '<Valute ID="1"><NumCode>000</NumCode><CharCode>$code</CharCode><Nominal>$nominal</Nominal>'
    '<Name>$name</Name><Value>$value</Value></Valute>';

void main() {
  const parser = BnmXmlParser();

  test('real bnm.md answer: date, 40 currencies plus MDL, values and nominals', () {
    final rates = parser.parse(readFixture(), retrievedAt)!;

    expect(rates.date, DateTime.utc(2026, 12, 2));
    expect(rates.currencies, hasLength(41));
    expect(rates.find('EUR')!.rateInMdl, 20.15);
    expect(rates.find('HUF')!.nominal, 100);
    expect(rates.find('MDL')!.unitRate, 1);
    expect(rates.retrievedAt, retrievedAt);
  });

  test('currencies are sorted by code', () {
    final codes = parser.parse(readFixture(), retrievedAt)!.currencies.map((c) => c.code).toList();

    expect(codes, [...codes]..sort());
  });

  test('empty body and ValCurs without currencies mean "no rates"', () {
    expect(parser.parse('', retrievedAt), isNull);
    expect(parser.parse('  \n', retrievedAt), isNull);
    expect(parser.parse(xml('28.11.2026'), retrievedAt), isNull);
  });

  test('not XML or another document is malformed', () {
    for (final body in ['<html><body>Not found</body>', 'not xml', '<Rates Date="02.12.2026"><Valute/></Rates>']) {
      expect(() => parser.parse(body, retrievedAt), throwsA(isA<MalformedRatesException>()), reason: body);
    }
  });

  test('invalid date is malformed', () {
    for (final date in ['', '2026-12-02', '31.02.2026', '2.12.2026']) {
      expect(
        () => parser.parse(xml(date, [valute('EUR', '1', '20.15')]), retrievedAt),
        throwsA(isA<MalformedRatesException>()),
        reason: date,
      );
    }
  });

  test('invalid currency fields are malformed', () {
    final cases = [
      ['EU', '1', '20.15'],
      ['EUR', '0', '20.15'],
      ['EUR', '-1', '20.15'],
      ['EUR', '1.5', '20.15'],
      ['EUR', '1', '0'],
      ['EUR', '1', '-20.15'],
      ['EUR', '1', '20,15'],
      ['EUR', '1', 'abc'],
    ];
    for (final [code, nominal, value] in cases) {
      expect(
        () => parser.parse(xml('02.12.2026', [valute(code, nominal, value)]), retrievedAt),
        throwsA(isA<MalformedRatesException>()),
        reason: '$code $nominal $value',
      );
    }
  });

  test('duplicate code: the first occurrence wins', () {
    final rates = parser.parse(xml('02.12.2026', [valute('EUR', '1', '20.15'), valute('EUR', '1', '99')]), retrievedAt)!;

    expect(rates.find('EUR')!.rateInMdl, 20.15);
    expect(rates.currencies, hasLength(2));
  });

  test('lower-case code is normalised and empty name falls back to the code', () {
    final eur = parser.parse(xml('02.12.2026', [valute(' eur ', '1', '20.15', name: '')]), retrievedAt)!.find('EUR')!;

    expect(eur.name, 'EUR');
  });
}
