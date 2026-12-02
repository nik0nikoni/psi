import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'data/bnm_rate_source.dart';
import 'data/file_rate_store.dart';
import 'data/system_clock.dart';
import 'domain/rate_service.dart';
import 'ui/app.dart';
import 'ui/comparison_controller.dart';
import 'ui/converter_controller.dart';

/// Overrides bnm.md for integration tests: `--dart-define=BNM_BASE_URL=http://10.0.2.2:8080/`.
const _baseUrlOverride = String.fromEnvironment('BNM_BASE_URL');

// Composition root: dependencies are created and wired here by hand.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final folder = await getApplicationSupportDirectory();
  const clock = SystemClock();
  final source = BnmRateSource(
    client: http.Client(),
    clock: clock,
    baseUri: _baseUrlOverride.isEmpty ? null : Uri.parse(_baseUrlOverride),
  );
  final store = FileRateStore(File('${folder.path}/rates-cache.json'));
  final rateService = RateService(source: source, store: store, clock: clock);

  runApp(CurrencyApp(
    converter: ConverterController(rateService: rateService),
    week: ComparisonController(rateService: rateService, dayCount: 7),
    month: ComparisonController(rateService: rateService, dayCount: 30),
  ));
}
