import 'package:flutter/material.dart';

import '../domain/models.dart';

/// Yellow banner for notices (cached data, other date) and red one for errors.
class MessageBanner extends StatelessWidget {
  const MessageBanner({super.key, required this.text, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? colors.errorContainer : colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isError ? Icons.error_outline : Icons.cloud_off, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// Two currency pickers with a swap button between them.
class CurrencyPairPicker extends StatelessWidget {
  const CurrencyPairPicker({
    super.key,
    required this.currencies,
    required this.fromCode,
    required this.toCode,
    required this.onFromChanged,
    required this.onToChanged,
    required this.onSwap,
  });

  final List<Currency> currencies;
  final String? fromCode;
  final String? toCode;
  final ValueChanged<String?> onFromChanged;
  final ValueChanged<String?> onToChanged;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _picker('fromCurrency', 'Из', fromCode, onFromChanged)),
        IconButton(
          key: const Key('swapButton'),
          tooltip: 'Поменять местами',
          onPressed: currencies.isEmpty ? null : onSwap,
          icon: const Icon(Icons.swap_horiz),
        ),
        Expanded(child: _picker('toCurrency', 'В', toCode, onToChanged)),
      ],
    );
  }

  Widget _picker(String key, String label, String? value, ValueChanged<String?> onChanged) {
    final known = currencies.any((currency) => currency.code == value);
    return DropdownButtonFormField<String>(
      key: Key(key),
      initialValue: known ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      selectedItemBuilder: (_) => [for (final currency in currencies) Text(currency.code)],
      items: [
        for (final currency in currencies)
          DropdownMenuItem(
            value: currency.code,
            child: Text('${currency.code} — ${currency.name}', overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: currencies.isEmpty ? null : onChanged,
    );
  }
}
