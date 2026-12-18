import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme/app_typography.dart';
import '../utils/currency_formatter.dart';

/// TextInputFormatter that keeps only digits and formats them with Indonesian thousand separators.
class IdrInputFormatter extends TextInputFormatter {
  const IdrInputFormatter({this.maxDigits = 14});

  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawDigits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final clipped =
        rawDigits.length > maxDigits ? rawDigits.substring(0, maxDigits) : rawDigits;
    final parsed = int.tryParse(clipped) ?? 0;
    final formatted = CurrencyFormatter.formatNumberOnly(parsed);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class AmountInputField extends StatelessWidget {
  const AmountInputField({
    super.key,
    required this.controller,
    this.labelText = 'Nominal (IDR)',
    this.hintText = '0',
    this.errorText,
    this.onChanged,
  });

  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final String? errorText;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: const [IdrInputFormatter()],
      style: theme.textTheme.headlineSmall?.copyWith(
        fontFeatures: AppTypography.tabularFigures,
      ),
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        prefixText: 'Rp ',
        errorText: errorText,
      ),
      onChanged: (value) {
        onChanged?.call(CurrencyFormatter.parseIdr(value));
      },
    );
  }
}
