import 'dart:async';
import 'dart:io';

import 'package:currency_trends/data/bnm_rate_source.dart';
import 'package:currency_trends/domain/abstractions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../fakes.dart';

void main() {
  final date = DateTime.utc(2026, 12, 2);
  final clock = FixedClock(retrievedAt);

  BnmRateSource sourceWith(MockClientHandler handler, {Uri? baseUri, Duration? timeout}) => BnmRateSource(
        client: MockClient(handler),
        clock: clock,
        baseUri: baseUri,
        timeout: timeout ?? const Duration(seconds: 10),
      );

  http.Response ok(String body) => http.Response(body, 200, headers: {'content-type': 'text/xml; charset=utf-8'});

  test('requests the XML of bnm.md for the date', () async {
    final requested = <Uri>[];
    await sourceWith((request) async {
      requested.add(request.url);
      return ok(readFixture());
    }).fetch(date);

    expect(requested.single.toString(), 'https://www.bnm.md/en/official_exchange_rates?get_xml=1&date=02.12.2026');
  });

  test('a custom base address keeps its path', () {
    final source = sourceWith((_) async => ok(''), baseUri: Uri.parse('http://10.0.2.2:8080/bnm/'));

    expect(source.requestUri(DateTime.utc(2026, 1, 5)).toString(),
        'http://10.0.2.2:8080/bnm/en/official_exchange_rates?get_xml=1&date=05.01.2026');
  });

  test('200 returns parsed rates stamped with the clock', () async {
    final rates = await sourceWith((_) async => ok(readFixture())).fetch(date);

    expect(rates!.date, date);
    expect(rates.retrievedAt, retrievedAt);
  });

  test('404 and empty body mean "no rates"', () async {
    expect(await sourceWith((_) async => http.Response('', 404)).fetch(date), isNull);
    expect(await sourceWith((_) async => ok('')).fetch(date), isNull);
  });

  test('server error is "unavailable" with the status code', () async {
    for (final status in [500, 503, 403]) {
      await expectLater(
        sourceWith((_) async => http.Response('error', status)).fetch(date),
        throwsA(isA<RateSourceUnavailableException>().having((e) => e.message, 'message', contains('$status'))),
      );
    }
  });

  test('no network is "unavailable"', () async {
    await expectLater(
      sourceWith((_) async => throw const SocketException('Failed host lookup')).fetch(date),
      throwsA(isA<RateSourceUnavailableException>()),
    );
    await expectLater(
      sourceWith((_) async => throw http.ClientException('Connection refused')).fetch(date),
      throwsA(isA<RateSourceUnavailableException>()),
    );
  });

  test('slow answer is "unavailable" after the timeout', () async {
    final never = Completer<http.Response>();
    await expectLater(
      sourceWith((_) => never.future, timeout: const Duration(milliseconds: 50)).fetch(date),
      throwsA(isA<RateSourceUnavailableException>()),
    );
  });

  test('malformed body is "malformed"', () async {
    await expectLater(
      sourceWith((_) async => ok('<html>maintenance</html>')).fetch(date),
      throwsA(isA<MalformedRatesException>()),
    );
  });
}
