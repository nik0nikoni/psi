import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/abstractions.dart';
import '../domain/models.dart';
import 'bnm_xml_parser.dart';

class BnmRateSource implements RateSource {
  BnmRateSource({
    required this._client,
    required this._clock,
    Uri? baseUri,
    this.timeout = const Duration(seconds: 10),
    this.parser = const BnmXmlParser(),
  }) : _baseUri = baseUri ?? defaultBaseUri;

  static final defaultBaseUri = Uri.parse('https://www.bnm.md/');

  final http.Client _client;
  final Clock _clock;
  final Uri _baseUri;
  final Duration timeout;
  final BnmXmlParser parser;

  Uri requestUri(DateTime date) => _baseUri.resolve('en/official_exchange_rates').replace(
        queryParameters: {'get_xml': '1', 'date': _format(date)},
      );

  @override
  Future<DailyRates?> fetch(DateTime date) async {
    final http.Response response;
    try {
      response = await _client.get(requestUri(date)).timeout(timeout);
    } on TimeoutException {
      throw const RateSourceUnavailableException('bnm.md не ответил вовремя');
    } on SocketException {
      throw const RateSourceUnavailableException('нет подключения к интернету');
    } on http.ClientException {
      throw const RateSourceUnavailableException('нет связи с bnm.md');
    }

    // bnm.md answers 404 for days without published rates (future, not yet published).
    if (response.statusCode == HttpStatus.notFound) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RateSourceUnavailableException('bnm.md ответил ошибкой ${response.statusCode}');
    }

    return parser.parse(utf8.decode(response.bodyBytes, allowMalformed: true), _clock.now());
  }

  static String _format(DateTime date) =>
      '${_two(date.day)}.${_two(date.month)}.${date.year.toString().padLeft(4, '0')}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
