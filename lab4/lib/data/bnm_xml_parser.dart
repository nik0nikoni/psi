import 'package:xml/xml.dart';

import '../domain/abstractions.dart';
import '../domain/models.dart';

/// Reads the official_exchange_rates XML of bnm.md:
/// `<ValCurs Date="dd.MM.yyyy"><Valute><CharCode/><Nominal/><Name/><Value/></Valute>…</ValCurs>`.
class BnmXmlParser {
  const BnmXmlParser();

  static final _code = RegExp(r'^[A-Z]{3}$');
  static final _date = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$');
  static final _value = RegExp(r'^\d+(\.\d+)?$');

  /// Returns `null` when the answer has no currencies (no rates for the day).
  DailyRates? parse(String body, DateTime retrievedAt) {
    if (body.trim().isEmpty) {
      return null;
    }

    final XmlDocument document;
    try {
      document = XmlDocument.parse(body);
    } on XmlException {
      throw const MalformedRatesException('ответ bnm.md не является корректным XML');
    }

    final root = document.rootElement;
    if (root.name.local != 'ValCurs') {
      throw const MalformedRatesException('в ответе bnm.md нет списка курсов');
    }

    final date = _parseDate(root.getAttribute('Date'));
    final valutes = root.findElements('Valute').toList();
    if (valutes.isEmpty) {
      return null;
    }

    final currencies = <String, Currency>{};
    for (final valute in valutes) {
      final currency = _parseCurrency(valute);
      currencies.putIfAbsent(currency.code, () => currency);
    }

    return DailyRates(date: date, currencies: currencies.values.toList(), retrievedAt: retrievedAt);
  }

  static DateTime _parseDate(String? text) {
    final match = _date.firstMatch(text?.trim() ?? '');
    if (match != null) {
      final day = int.parse(match.group(1)!);
      final month = int.parse(match.group(2)!);
      final year = int.parse(match.group(3)!);
      final date = DateTime.utc(year, month, day);
      // DateTime silently rolls 31.02 over to March, so the parts are checked again.
      if (date.day == day && date.month == month && date.year == year) {
        return date;
      }
    }
    throw MalformedRatesException('некорректная дата курса «${text ?? ''}»');
  }

  static Currency _parseCurrency(XmlElement valute) {
    final code = _text(valute, 'CharCode').toUpperCase();
    if (!_code.hasMatch(code)) {
      throw MalformedRatesException('некорректный код валюты «$code»');
    }

    final nominalText = _text(valute, 'Nominal');
    final nominal = int.tryParse(nominalText);
    if (nominal == null || nominal <= 0 || nominalText.startsWith('+')) {
      throw MalformedRatesException('некорректный номинал «$nominalText» у $code');
    }

    final valueText = _text(valute, 'Value');
    final value = _value.hasMatch(valueText) ? double.parse(valueText) : 0;
    if (value <= 0) {
      throw MalformedRatesException('некорректный курс «$valueText» у $code');
    }

    final name = _text(valute, 'Name');
    return Currency(code: code, name: name.isEmpty ? code : name, nominal: nominal, rateInMdl: value.toDouble());
  }

  static String _text(XmlElement parent, String name) => parent.getElement(name)?.innerText.trim() ?? '';
}
