import 'package:flutter/material.dart';

import 'converter_controller.dart';
import 'widgets.dart';

class ConverterScreen extends StatelessWidget {
  const ConverterScreen({super.key, required this.controller});

  final ConverterController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (controller.isLoading) const LinearProgressIndicator(key: Key('loading')),
              MessageBanner(key: const Key('converterNotice'), text: controller.notice),
              MessageBanner(key: const Key('converterError'), text: controller.error, isError: true),
              TextField(
                key: const Key('amountField'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Сумма',
                  border: const OutlineInputBorder(),
                  errorText: controller.amountError.isEmpty ? null : controller.amountError,
                ),
                onChanged: controller.setAmount,
                onSubmitted: (_) => controller.convert(),
              ),
              const SizedBox(height: 16),
              CurrencyPairPicker(
                // The pickers are rebuilt when the selection changes from outside (swap, reload).
                key: ValueKey('${controller.fromCode}-${controller.toCode}-${controller.currencies.length}'),
                currencies: controller.currencies,
                fromCode: controller.fromCode,
                toCode: controller.toCode,
                onFromChanged: controller.setFrom,
                onToChanged: controller.setTo,
                onSwap: controller.swap,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('convertButton'),
                onPressed: controller.canConvert
                    ? () {
                        // Hide the keyboard so the result below the button is visible.
                        FocusScope.of(context).unfocus();
                        controller.convert();
                      }
                    : null,
                child: const Text('Конвертировать'),
              ),
              if (controller.error.isNotEmpty) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('retryButton'),
                  onPressed: controller.isLoading ? null : controller.load,
                  child: const Text('Повторить'),
                ),
              ],
              const SizedBox(height: 24),
              Text(controller.resultText, key: const Key('resultText'), style: textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(controller.unitRatesText, key: const Key('unitRatesText'), style: textTheme.bodyMedium),
              const SizedBox(height: 16),
              Text(controller.rateInfo, key: const Key('rateInfo'), style: textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }
}
